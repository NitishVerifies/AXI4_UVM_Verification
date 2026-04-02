// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_agent.sv
// Author    : Nitish
// Description:
//   UVM agent that bundles sequencer, driver, and monitor.
//   Supports both ACTIVE and PASSIVE modes:
//     • ACTIVE  – instantiates sequencer + driver + monitor
//     • PASSIVE – instantiates monitor only (no stimulus generation)
//   Analysis ports are re-exported to the environment level so the
//   scoreboard and coverage collector can connect to them directly.
// =============================================================================

`ifndef AXI4_AGENT
`define AXI4_AGENT

class axi4_agent extends uvm_agent;

    `uvm_component_utils(axi4_agent)

    // ---- Sub-components ----
    axi4_sequencer sequencer_h;
    axi4_driver    driver_h;
    axi4_monitor   monitor_h;

    // ---- Analysis ports re-exported from monitor ----
    uvm_analysis_port #(axi4_seq_item) ap_write;
    uvm_analysis_port #(axi4_seq_item) ap_read;

    function new(string name = "axi4_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // -------------------------------------------------------------------------
    // build_phase
    // -------------------------------------------------------------------------
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // Always create the monitor (needed even in passive mode)
        monitor_h = axi4_monitor::type_id::create("monitor_h", this);

        if (get_is_active() == UVM_ACTIVE) begin
            sequencer_h = axi4_sequencer::type_id::create("sequencer_h", this);
            driver_h    = axi4_driver::type_id::create("driver_h",    this);
        end
    endfunction

    // -------------------------------------------------------------------------
    // connect_phase
    // -------------------------------------------------------------------------
    function void connect_phase(uvm_phase phase);
        // Wire driver's seq_item_port to sequencer's seq_item_export
        if (get_is_active() == UVM_ACTIVE)
            driver_h.seq_item_port.connect(sequencer_h.seq_item_export);

        // Re-export monitor analysis ports
        ap_write = monitor_h.ap_write;
        ap_read  = monitor_h.ap_read;
    endfunction

endclass

`endif // AXI4_AGENT
