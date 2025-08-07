// SystemVerilog Assertions Examples for RTL Verification
// Complete set of practical SVA patterns for LinkedIn demonstration

module sva_examples (
    input  logic        clk,
    input  logic        rst_n,
    
    // FIFO interface
    input  logic        wr_en,
    input  logic        rd_en,
    input  logic        full,
    input  logic        empty,
    input  logic [7:0]  fifo_count,
    
    // AXI-like handshake interface  
    input  logic        valid,
    input  logic        ready,
    input  logic [31:0] data,
    
    // State machine interface
    input  logic [2:0]  state,
    input  logic        req,
    input  logic        ack,
    
    // Memory interface
    input  logic        mem_wr,
    input  logic        mem_rd,
    input  logic [15:0] addr,
    input  logic        addr_valid
);

    // State machine states
    parameter IDLE = 3'b000;
    parameter ACTIVE = 3'b001;
    parameter WAIT = 3'b010;

    //=================================================================
    // 1. BASIC ASSERTIONS - Fundamental SVA Patterns
    //=================================================================
    
    // Basic implication - if condition then result
    property basic_req_ack;
        @(posedge clk) disable iff (!rst_n)
        req |-> ##[1:3] ack;
    endproperty
    basic_req_ack_check: assert property (basic_req_ack)
        else $error("Request not acknowledged within 1-3 cycles");
    
    // Reset check - system returns to idle after reset
    property reset_to_idle;
        @(posedge clk) 
        $rose(rst_n) |=> ##2 (state == IDLE);
    endproperty
    reset_to_idle_check: assert property (reset_to_idle)
        else $error("State not IDLE after reset release");

    //=================================================================
    // 2. FIFO VERIFICATION ASSERTIONS
    //=================================================================
    
    // FIFO overflow protection
    property fifo_no_overflow;
        @(posedge clk) disable iff (!rst_n)
        wr_en |-> !full;
    endproperty
    fifo_overflow_check: assert property (fifo_no_overflow)
        else $error("FIFO write attempted when full - overflow risk!");
    
    // FIFO underflow protection  
    property fifo_no_underflow;
        @(posedge clk) disable iff (!rst_n)
        rd_en |-> !empty;
    endproperty
    fifo_underflow_check: assert property (fifo_no_underflow)
        else $error("FIFO read attempted when empty - underflow!");
    
    // FIFO count consistency
    property fifo_count_increment;
        @(posedge clk) disable iff (!rst_n)
        (wr_en && !rd_en && !full) |=> 
        (fifo_count == ($past(fifo_count) + 1));
    endproperty
    fifo_count_inc_check: assert property (fifo_count_increment)
        else $error("FIFO count not incremented correctly");

    //=================================================================
    // 3. HANDSHAKE PROTOCOL ASSERTIONS  
    //=================================================================
    
    // Valid-ready handshake - data must be stable when valid and not ready
    property handshake_data_stable;
        @(posedge clk) disable iff (!rst_n)
        (valid && !ready) |=> $stable(data);
    endproperty
    handshake_stable_check: assert property (handshake_data_stable)
        else $error("Data changed while valid=1 and ready=0");
    
    // Valid signal cannot drop until handshake completes
    property valid_until_ready;
        @(posedge clk) disable iff (!rst_n)
        (valid && !ready) |=> valid;
    endproperty
    valid_hold_check: assert property (valid_until_ready)
        else $error("Valid dropped before ready received");
    
    // Ready can only be asserted when valid is high (optional protocol check)
    property ready_only_when_valid;
        @(posedge clk) disable iff (!rst_n)
        ready |-> valid;
    endproperty
    ready_valid_check: assume property (ready_only_when_valid); // Use assume for input constraints

    //=================================================================
    // 4. ADVANCED TIMING ASSERTIONS
    //=================================================================
    
    // Sequence matching - specific pattern detection
    sequence req_sequence;
        @(posedge clk) req ##1 !req ##1 req;
    endsequence
    
    property req_pattern_response;
        @(posedge clk) disable iff (!rst_n)
        req_sequence |-> ##[1:5] ack;
    endproperty
    req_pattern_check: assert property (req_pattern_response)
        else $error("Required sequence not followed by ack");
    
    // Variable delay assertion using throughout
    property addr_valid_throughout;
        @(posedge clk) disable iff (!rst_n)
        (mem_wr || mem_rd) |-> (addr_valid throughout (mem_wr || mem_rd));
    endproperty
    addr_valid_check: assert property (addr_valid_throughout)
        else $error("Address not valid during memory operation");

    //=================================================================
    // 5. COVERAGE PROPERTIES - Same syntax, different purpose
    //=================================================================
    
    // Cover interesting scenarios for verification completeness
    cover_full_fifo: cover property (
        @(posedge clk) disable iff (!rst_n)
        $rose(full)
    );
    
    cover_back_to_back_transfers: cover property (
        @(posedge clk) disable iff (!rst_n) 
        (valid && ready) ##1 (valid && ready)
    );
    
    cover_reset_during_transfer: cover property (
        @(posedge clk) 
        (valid && !rst_n)
    );

    //=================================================================
    // 6. STATE MACHINE VERIFICATION
    //=================================================================
    
    // State transitions are valid
    property valid_state_transitions;
        @(posedge clk) disable iff (!rst_n)
        (state == IDLE) |-> ##1 ((state == IDLE) || (state == ACTIVE));
    endproperty
    state_transition_check: assert property (valid_state_transitions)
        else $error("Invalid state transition detected");
    
    // Eventually property - system should not stay in WAIT forever
    property eventually_exit_wait;
        @(posedge clk) disable iff (!rst_n)
        (state == WAIT) |-> ##[1:100] (state != WAIT);
    endproperty  
    exit_wait_check: assert property (eventually_exit_wait)
        else $error("System stuck in WAIT state too long");

    //=================================================================
    // 7. UTILITY ASSERTIONS - Common patterns
    //=================================================================
    
    // One-hot check for state encoding
    property state_onehot;
        @(posedge clk) disable iff (!rst_n)
        $onehot(state);
    endproperty
    state_onehot_check: assert property (state_onehot)
        else $error("State encoding not one-hot");
    
    // Mutex check - two signals should never be active simultaneously  
    property mutex_wr_rd;
        @(posedge clk) disable iff (!rst_n)
        !(mem_wr && mem_rd);
    endproperty
    mutex_check: assert property (mutex_wr_rd)
        else $error("Memory read and write active simultaneously");

    //=================================================================
    // 8. FORMAL VERIFICATION FRIENDLY ASSERTIONS
    //=================================================================
    
    // Assume input constraints for formal verification
    input_constraint_req: assume property (
        @(posedge clk) disable iff (!rst_n)
        req |-> ##[1:10] !req  // Req pulses have gaps
    );
    
    // Liveness property - system should always eventually respond  
    property liveness_ack;
        @(posedge clk) disable iff (!rst_n)
        req |-> s_eventually ack;
    endproperty
    liveness_check: assert property (liveness_ack)
        else $error("System not responsive - liveness violation");

endmodule