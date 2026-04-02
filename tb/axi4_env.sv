// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_env.sv
// Author    : Nitish
// Description:
//   Top-level UVM environment.  Instantiates:
//     • axi4_agent       (active – drives and monitors stimulus)
//     • axi4_scoreboard  (reference model + response checker)
//     • axi4_coverage    (functional coverage collector)
//   Connects the monitor's analysis ports to the scoreboard FIFOs and
//   the coverage subscriber exports.
// =============================================================================

`ifndef AXI4_ENV
`define AXI4_ENV

class axi4_env extends uvm_env;

    `uvm_component_utils(axi4_env)

    // ---- Sub-components ----
    axi4_agent       agent_h;
    axi4_scoreboard  scoreboard_h;
    axi4_coverage    coverage_h;

    function new(string name = "axi4_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // -------------------------------------------------------------------------
    // build_phase
    // -------------------------------------------------------------------------
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agent_h      = axi4_agent::type_id::create("agent_h",      this);
        scoreboard_h = axi4_scoreboard::type_id::create("scoreboard_h", this);
        coverage_h   = axi4_coverage::type_id::create("coverage_h",    this);
    endfunction

    // -------------------------------------------------------------------------
    // connect_phase – wire analysis ports
    // -------------------------------------------------------------------------
    function void connect_phase(uvm_phase phase);
        // Monitor → Scoreboard FIFOs
        agent_h.ap_write.connect(scoreboard_h.wr_fifo.analysis_export);
        agent_h.ap_read.connect(scoreboard_h.rd_fifo.analysis_export);

        // Monitor → Coverage Subscriber
        agent_h.ap_write.connect(coverage_h.wr_export);
        agent_h.ap_read.connect(coverage_h.rd_export);
    endfunction

endclass

`endif // AXI4_ENV
