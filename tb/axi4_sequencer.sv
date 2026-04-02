// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_sequencer.sv
// Author    : Nitish
// Description:
//   UVM sequencer for AXI4-Lite.  Extends uvm_sequencer parameterised on
//   axi4_seq_item.  No custom logic required at this level – all arbitration
//   and flow control is handled by the UVM base class.  The class is provided
//   as a named component so tests can instantiate it with factory overrides.
// =============================================================================

`ifndef AXI4_SEQUENCER
`define AXI4_SEQUENCER

class axi4_sequencer extends uvm_sequencer #(axi4_seq_item);

    `uvm_component_utils(axi4_sequencer)

    function new(string name = "axi4_sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass

`endif // AXI4_SEQUENCER
