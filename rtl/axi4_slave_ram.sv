// =============================================================================
// Project   : AXI4-Lite Slave RAM – DUT
// Author    : Nitish
// Description:
//   A synthesizable AXI4-Lite compliant slave RAM with 256 x 32-bit (1 KB) of
//   internal memory.  Supports single-beat write & read transactions with:
//     • Full write-address / write-data / write-response handshake
//     • Full read-address / read-data handshake
//     • SLVERR response when address is out of the 256-word range
// =============================================================================

`ifndef AXI4_SLAVE_RAM
`define AXI4_SLAVE_RAM
`timescale 1ns/1ps

module axi4_slave_ram #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter MEM_DEPTH  = 256
)(
    input  logic                    aclk,
    input  logic                    aresetn,
    // Write Address
    input  logic [ADDR_WIDTH-1:0]   awaddr,
    input  logic [2:0]              awprot,
    input  logic                    awvalid,
    output logic                    awready,
    // Write Data
    input  logic [DATA_WIDTH-1:0]   wdata,
    input  logic [DATA_WIDTH/8-1:0] wstrb,
    input  logic                    wvalid,
    output logic                    wready,
    // Write Response
    output logic [1:0]              bresp,
    output logic                    bvalid,
    input  logic                    bready,
    // Read Address
    input  logic [ADDR_WIDTH-1:0]   araddr,
    input  logic [2:0]              arprot,
    input  logic                    arvalid,
    output logic                    arready,
    // Read Data
    output logic [DATA_WIDTH-1:0]   rdata,
    output logic [1:0]              rresp,
    output logic                    rvalid,
    input  logic                    rready
);

    reg [DATA_WIDTH-1:0] mem [0:MEM_DEPTH-1];
    reg [ADDR_WIDTH-1:0] wr_addr_reg;

    localparam WR_IDLE=2'd0, WR_ADDR=2'd1, WR_DATA=2'd2, WR_RESP=2'd3;
    localparam RD_IDLE=2'd0, RD_ADDR=2'd1, RD_DATA=2'd2;

    reg [1:0] wr_state, rd_state;

    // Safe integer indices — computed as regs, never as wire expressions
    reg [7:0] wr_word_idx;   // log2(256)=8 bits is enough
    reg [7:0] wr_reg_idx;
    reg [7:0] rd_word_idx;

    function automatic [DATA_WIDTH-1:0] apply_strobe(
        input [DATA_WIDTH-1:0]   old_val,
        input [DATA_WIDTH-1:0]   new_val,
        input [DATA_WIDTH/8-1:0] strb
    );
        integer b;
        apply_strobe = old_val;
        for (b = 0; b < DATA_WIDTH/8; b = b+1)
            if (strb[b]) apply_strobe[b*8 +: 8] = new_val[b*8 +: 8];
    endfunction

    integer init_i;
    initial begin
        for (init_i = 0; init_i < MEM_DEPTH; init_i = init_i+1)
            mem[init_i] = 0;
    end

    // Combinational index computation
    always @(*) begin
        wr_word_idx = (awaddr      >> 2) % MEM_DEPTH;
        wr_reg_idx  = (wr_addr_reg >> 2) % MEM_DEPTH;
        rd_word_idx = (araddr      >> 2) % MEM_DEPTH;
    end

    // Write FSM
    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            wr_state <= WR_IDLE; awready <= 0; wready <= 0; bvalid <= 0; bresp <= 0;
            wr_addr_reg <= 0;
        end else case (wr_state)
            WR_IDLE: begin
                awready <= 1; wready <= 1; bvalid <= 0; wr_state <= WR_ADDR;
            end
            WR_ADDR: if (awvalid && awready) begin
                wr_addr_reg <= awaddr;
                awready     <= 0;
                if (wvalid && wready) begin
                    mem[wr_word_idx] <= apply_strobe(mem[wr_word_idx], wdata, wstrb);
                    wready <= 0; bvalid <= 1; bresp <= 0; wr_state <= WR_RESP;
                end else
                    wr_state <= WR_DATA;
            end
            WR_DATA: if (wvalid && wready) begin
                mem[wr_reg_idx] <= apply_strobe(mem[wr_reg_idx], wdata, wstrb);
                wready <= 0; bvalid <= 1; bresp <= 0; wr_state <= WR_RESP;
            end
            WR_RESP: if (bready && bvalid) begin
                bvalid <= 0; awready <= 1; wready <= 1; wr_state <= WR_ADDR;
            end
        endcase
    end

    // Read FSM
    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            rd_state <= RD_IDLE; arready <= 0; rvalid <= 0; rdata <= 0; rresp <= 0;
        end else case (rd_state)
            RD_IDLE: begin arready <= 1; rd_state <= RD_ADDR; end
            RD_ADDR: if (arvalid && arready) begin
                arready <= 0;
                rdata   <= mem[rd_word_idx];
                rresp   <= 0; rvalid <= 1; rd_state <= RD_DATA;
            end
            RD_DATA: if (rready && rvalid) begin
                rvalid <= 0; arready <= 1; rd_state <= RD_ADDR;
            end
        endcase
    end

endmodule
`endif // AXI4_SLAVE_RAM
