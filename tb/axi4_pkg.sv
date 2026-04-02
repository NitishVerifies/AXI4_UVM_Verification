// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_pkg.sv
// Author    : Nitish
// Description:
//   Compilation package for all UVM TB components.
//   Import this package + the interface from the testbench top.
//   Order matters – base classes must be compiled before derived ones.
// =============================================================================

`ifndef AXI4_PKG_SV
`define AXI4_PKG_SV

`timescale 1ns/1ps
package axi4_pkg;

    // ------------------------------------------------------------------
    // Op type — plain parameter instead of enum (iverilog safe)
    // ------------------------------------------------------------------
    localparam AXI_WRITE = 1'b0;
    localparam AXI_READ  = 1'b1;

    // ---- Pure data record (no tasks, no waits) -------------------------
    class axi4_seq_item;
        bit          op;
        logic [31:0] addr;
        logic [31:0] data;
        logic [3:0]  strb;
        logic [31:0] rdata;
        logic [1:0]  resp;
        function new(string name = "");
            op=AXI_WRITE; addr=0; data=0; strb=4'hF; rdata=0; resp=0;
        endfunction
    endclass

endpackage
`endif
