// Connect the detector monitor to the scoreboard through the analysis port.
class peripheral_environment extends uvm_env;
  // Utility declaration
  `uvm_component_utils(peripheral_environment)

  // Agent method instantiation
  peripheral_agent agent;

  // ScoreBoard method instantiation
  peripheral_scoreboard scoreboard;

  // Constructor
  function new(input string name = "peripheral_environment",  // Instance name in the UVM hierarchy.
               input uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(  /* Create agent and checker. */ uvm_phase phase);
    super.build_phase(phase);
    // Create agent method
    agent = peripheral_agent::type_id::create("agent", this);

    // Create scoreboard method
    scoreboard = peripheral_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(  /* Connect analysis transactions. */ uvm_phase phase);
    super.connect_phase(phase);

    // Connecting the driver and sequencer port
    agent.monitor.mon_analysis_port.connect(scoreboard.m_analysis_imp);
  endfunction
endclass : peripheral_environment
