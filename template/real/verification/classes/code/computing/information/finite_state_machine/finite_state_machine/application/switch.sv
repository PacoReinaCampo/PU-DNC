// Route valid transfers to A through ADDR_DIV and to B above it. A synchronous low reset clears both outputs.
module switch #(
  // Address and payload widths followed by the last address routed to port A.
  parameter ADDR_WIDTH = 8,
  parameter DATA_WIDTH = 16,
  parameter ADDR_DIV   = 8'h3F
) (
  // Rising-edge clock, synchronous low reset and request valid flag.
  input clk,
  input rst_n,
  input vld,

  // Address and payload captured together for a valid transfer.
  input [ADDR_WIDTH-1:0] addr,
  input [DATA_WIDTH-1:0] data,

  // Registered output for addresses at or below the split.
  output reg [ADDR_WIDTH-1:0] addr_a,
  output reg [DATA_WIDTH-1:0] data_a,

  // Registered output for addresses above the split.
  output reg [ADDR_WIDTH-1:0] addr_b,
  output reg [DATA_WIDTH-1:0] data_b
);

  // Clear the unselected port on each transfer and hold both outputs while idle.
  always @(posedge clk) begin : p_route_transfer
    if (!rst_n) begin
      addr_a <= 0;
      data_a <= 0;
      addr_b <= 0;
      data_b <= 0;
    end else begin
      if (vld) begin
        if (addr >= 0 & addr <= ADDR_DIV) begin
          addr_a <= addr;
          data_a <= data;
          addr_b <= 0;
          data_b <= 0;
        end else begin
          addr_a <= 0;
          data_a <= 0;
          addr_b <= addr;
          data_b <= data;
        end
      end
    end
  end
endmodule : switch
