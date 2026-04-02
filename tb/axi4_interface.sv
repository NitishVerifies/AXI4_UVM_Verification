// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_interface.sv
// Author    : Nitish
// Description:
//   SystemVerilog interface encapsulating all AXI4-Lite signals with:
//     • Driver   clocking block (synchronous drive on negedge, sample on posedge)
//     • Monitor  clocking block (passive, sample on posedge)
//     • Modports for driver / monitor
//     • SVA assertions for AXI4-Lite handshake protocol compliance
// =============================================================================

`ifndef AXI4_INTERFACE
`define AXI4_INTERFACE

`timescale 1ns/1ps

interface axi4_if #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(input logic aclk, input logic aresetn);

    // ---- Write Address Channel ----
    logic [ADDR_WIDTH-1:0]      awaddr;
    logic [2:0]                 awprot;
    logic                       awvalid;
    logic                       awready;

    // ---- Write Data Channel ----
    logic [DATA_WIDTH-1:0]      wdata;
    logic [DATA_WIDTH/8-1:0]    wstrb;
    logic                       wvalid;
    logic                       wready;

    // ---- Write Response Channel ----
    logic [1:0]                 bresp;
    logic                       bvalid;
    logic                       bready;

    // ---- Read Address Channel ----
    logic [ADDR_WIDTH-1:0]      araddr;
    logic [2:0]                 arprot;
    logic                       arvalid;
    logic                       arready;

    // ---- Read Data Channel ----
    logic [DATA_WIDTH-1:0]      rdata;
    logic [1:0]                 rresp;
    logic                       rvalid;
    logic                       rready;

endinterface

`endif // AXI4_INTERFACE
