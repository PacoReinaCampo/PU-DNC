// Respond to memory transfers for the bus verification environment.
module peripheral_design #(
  // Memory Size
  parameter MEMORY_SIZE = 256
) (
  // Clock and controls for the test interface.
  input clk,
  input rst,

  // Cycle qualification and response signals.
  input             stb_i,
  input             stb_ack_o,
  output reg        d_ack_o,
  input      [31:0] adri_i,
  output reg [31:0] adro_o,
  input      [ 3:0] size_i,
  input      [ 1:0] type_i,
  input      [ 2:0] prot_i,
  input             lock_i,
  input             we_i,
  input      [31:0] d_i,
  output reg [31:0] q_o,
  output reg        ack_o,
  output reg        err_o,

  // Request a read from the peripheral.
  output sig_read,
  output sig_write
);

  // Cycle type identifiers for classic and burst transfers.
  localparam [2:0] CTI_CLASSIC = 3'b000;
  localparam [2:0] CTI_CONST_BURST = 3'b001;
  localparam [2:0] CTI_INC_BURST = 3'b010;
  localparam [2:0] CTI_END_OF_BURST = 3'b111;

  // Burst address progression and wrapping modes.
  localparam [1:0] BTE_LINEAR = 2'd0;
  localparam [1:0] BTE_WRAP_4 = 2'd1;
  localparam [1:0] BTE_WRAP_8 = 2'd2;
  localparam [1:0] BTE_WRAP_16 = 2'd3;


  // Registered address used to continue a burst.
  reg [31:0] adr_r;

  // Predicted address of the next burst beat.
  wire [31:0] next_adr;

  // Request is valid only while both cycle and strobe are asserted.
  wire valid = lock_i & stb_i;

  // Previous transfer validity for detecting a new cycle.
  reg valid_r;

  // Remember whether the previous beat ended a burst.
  reg is_last_r;

  // Choose the external address at the start of each new cycle.
  wire new_cycle = (valid & !valid_r) | is_last_r;

  // Address used to select the current word.
  wire [31:0] adr = new_cycle ? adri_i : next_adr;

  // Commit writes only on acknowledged transfers.
  wire ram_we = we_i & valid & ack_o;

  // Storage indexed by the decoded word address.
  reg [31:0] memory[0:MEMORY_SIZE-1];

  // Recognize the last transfer of a Wishbone cycle.
  function is_last;
    // Wishbone cycle type used to detect the end of a burst.
    input [2:0] cti;
    begin
      case (cti)
        CTI_CLASSIC:      is_last = 1'b1;
        CTI_CONST_BURST:  is_last = 1'b0;
        CTI_INC_BURST:    is_last = 1'b0;
        CTI_END_OF_BURST: is_last = 1'b1;
      endcase
    end
  endfunction

  // Advance a linear or wrapping Wishbone burst address.
  function [31:0] wb_next_adr;
    // Address of the current data transfer.
    input [31:0] adri_i;
    input [2:0] prot_i;
    input [2:0] type_i;

    // Data width in bits sets the address increment.
    input integer dw;

    // Address used to select the current word.
    reg [31:0] adr;

    // Logarithm of the number of bytes per word.
    integer shift;

    begin
      if (dw == 64) begin
        shift = 3;
      end else if (dw == 32) begin
        shift = 2;
      end else if (dw == 16) begin
        shift = 1;
      end else begin
        shift = 0;
      end
      adr = adri_i >> shift;
      if (prot_i == CTI_INC_BURST) begin
        case (type_i)
          BTE_LINEAR:  adr = adr + 1;
          BTE_WRAP_4:  adr = {adr[31:2], adr[1:0] + 2'd1};
          BTE_WRAP_8:  adr = {adr[31:3], adr[2:0] + 3'd1};
          BTE_WRAP_16: adr = {adr[31:4], adr[3:0] + 4'd1};
        endcase
      end
      wb_next_adr = adr << shift;
    end
  endfunction

  assign next_adr = wb_next_adr(adr_r, prot_i, type_i, 32);

  // Record whether the accepted beat completes the burst.
  always @(posedge clk or posedge rst) begin : p_update_is_last_r
    if (rst) begin
      is_last_r <= 0;
    end else begin
      is_last_r <= is_last(prot_i);
    end
  end

  // Capture transfer state for the following Wishbone cycle.
  always @(posedge clk or posedge rst) begin : p_update_adr_r
    if (rst) begin
      adr_r   <= 32'b0;
      valid_r <= 1'b0;
      ack_o   <= 1'b0;
    end else begin
      adr_r   <= adr;
      valid_r <= valid;
      ack_o   <= valid & (!((prot_i == 3'b000) | (prot_i == 3'b111)) | !ack_o);
    end
  end

  // Drive the bus error indication.
  always @(posedge clk or posedge rst) begin : p_update_err_o
    if (rst) begin
      err_o <= 1'b0;
    end else begin
      if (adri_i > MEMORY_SIZE) begin
        err_o <= 1'b1;
      end else begin
        err_o <= 1'b0;
      end
    end
  end

  // Capture the output at the active clock edge.
  always @(posedge clk) begin : p_update_q_o
    if (ram_we & size_i[0]) begin
      memory[adr_r[31:2]][7:0] <= d_i[7:0];
    end

    if (ram_we & size_i[1]) begin
      memory[adr_r[31:2]][15:8] <= d_i[15:8];
    end

    if (ram_we & size_i[2]) begin
      memory[adr_r[31:2]][23:16] <= d_i[23:16];
    end

    if (ram_we & size_i[3]) begin
      memory[adr_r[31:2]][31:24] <= d_i[31:24];
    end

    q_o <= memory[adr[31:2]];
  end

endmodule : peripheral_design
