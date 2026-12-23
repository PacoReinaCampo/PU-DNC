// Detect the serial sequence 1011. The final state asserts the output until the next rising edge.
module fsm (
  // Clock and synchronous low reset for the detector.
  input  clk,
  input  rst_n,
  // Serial sample and registered-state match indication.
  input  in,
  output out
);

  // Prefix states for the sequence 1011 and the full-match state.
  parameter STATE_IDLE = 0;
  parameter STATE_SEEN_1 = 1;
  parameter STATE_SEEN_10 = 2;
  parameter STATE_SEEN_101 = 3;
  parameter STATE_MATCH = 4;

  // Registered prefix and combinational successor.
  reg [2:0] current_state;
  reg [2:0] next_state;

  assign out = current_state == STATE_MATCH ? 1 : 0;

  // Reset the sequence on a low sample of rst_n.
  always @(posedge clk) begin : p_register_state
    if (!rst_n) begin
      current_state <= STATE_IDLE;
    end else begin
      current_state <= next_state;
    end
  end

  // Advance or restart the prefix match from the current input bit.
  always @(current_state or in) begin : p_decode_transition
    case (current_state)
      STATE_IDLE: begin
        if (in) begin
          next_state = STATE_SEEN_1;
        end else begin
          next_state = STATE_IDLE;
        end
      end

      STATE_SEEN_1: begin
        if (in) begin
          next_state = STATE_IDLE;
        end else begin
          next_state = STATE_SEEN_10;
        end
      end

      STATE_SEEN_10: begin
        if (in) begin
          next_state = STATE_SEEN_101;
        end else begin
          next_state = STATE_IDLE;
        end
      end

      STATE_SEEN_101: begin
        if (in) begin
          next_state = STATE_MATCH;
        end else begin
          next_state = STATE_IDLE;
        end
      end

      STATE_MATCH: begin
        next_state = STATE_IDLE;
      end
    endcase
  end
endmodule : fsm
