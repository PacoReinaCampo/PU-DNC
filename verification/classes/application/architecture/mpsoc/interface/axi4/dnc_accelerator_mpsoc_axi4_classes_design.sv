// Bind the shared tasks/verilog/application/architecture/mpsoc/interface/axi4 fixture to the classes virtual interface.
module dnc_accelerator_mpsoc_axi4_classes_design (
  // Transaction interface shared by the driver and monitor.
  dnc_accelerator_if vif
);
  // Check the sequence of request and completion events.
  dnc_accelerator_mpsoc_classes_monitor u_monitor (
    vif.clk,
    vif.rst_n,
    vif.start,
    vif.ready
  );
  // Connect the transaction driver to the shared test fixture.
  dnc_accelerator_mpsoc_axi4_design u_fixture (
    .clk   (vif.clk),
    .rst_n (vif.rst_n),
    .start (vif.start),
    .op    (vif.op),
    .a     (vif.a),
    .b     (vif.b),
    .ready (vif.ready),
    .result(vif.result),
    .flag  (vif.flag)
  );
endmodule : dnc_accelerator_mpsoc_axi4_classes_design
