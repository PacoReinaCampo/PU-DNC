`timescale 1ns / 1ps

// Build architecture-specific register transactions in execution order.
package dnc_accelerator_pu_steps_pkg;
  import dnc_accelerator_vectors_pkg::*;
  // Number of bus vectors preceding the controller stimulus.
  localparam int ARCH_COUNT = 7;

  function automatic vector_t arch_step(input int index,  // Index of the current stimulus vector.
                                        input bit halfword);
    case (index)
      // SISD: the second bank must not alias the first.
      0:       return write_reg(64'h0, 64'h25, 1'b0);
      1:       return read_reg(64'h100, 64'h0, !halfword);
      2:       return read_reg(64'h200, 64'h0, !halfword);
      3:       return read_reg(64'h0, 64'h25, 1'b0);
      4:       return write_reg(64'h4, 64'h5, 1'b0);
      5:       return write_reg(64'h8, 64'h3, 1'b0);
      6:       return read_reg(64'h10, 64'h20, 1'b0);
      default: $fatal(1, "Invalid architecture vector %0d", index);
    endcase
  endfunction
endpackage : dnc_accelerator_pu_steps_pkg
