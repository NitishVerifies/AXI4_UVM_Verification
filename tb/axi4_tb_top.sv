// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_tb_top.sv
// Author    : Nitish
// Description:
//   Top-level testbench module.  Responsibilities:
//     1. Instantiate and connect the DUT (axi4_slave_ram).
//     2. Instantiate the AXI4 interface and connect it to the DUT.
//     3. Generate clock and active-low reset sequences.
//     4. Register the virtual interface in the UVM config DB.
//     5. Call run_test() to hand control to UVM.
//     6. Dump VCD waveform for debugging.
// =============================================================================

`timescale 1ns/1ps
`include "axi4_pkg.sv"
`include "axi4_interface.sv"

module axi4_tb_top;

    import axi4_pkg::*;

    // ------------------------------------------------------------------ //
    //  Clock & reset
    // ------------------------------------------------------------------ //
    logic aclk    = 0;
    logic aresetn = 0;
    always #5 aclk = ~aclk;
    initial begin aresetn=0; repeat(4) @(posedge aclk); aresetn=1; end

    // ------------------------------------------------------------------ //
    //  Interface & DUT
    // ------------------------------------------------------------------ //
    axi4_if #(32,32) bus (.aclk(aclk),.aresetn(aresetn));

    axi4_slave_ram #(.ADDR_WIDTH(32),.DATA_WIDTH(32),.MEM_DEPTH(256)) dut (
        .aclk(aclk),.aresetn(aresetn),
        .awaddr(bus.awaddr),.awprot(bus.awprot),
        .awvalid(bus.awvalid),.awready(bus.awready),
        .wdata(bus.wdata),.wstrb(bus.wstrb),
        .wvalid(bus.wvalid),.wready(bus.wready),
        .bresp(bus.bresp),.bvalid(bus.bvalid),.bready(bus.bready),
        .araddr(bus.araddr),.arprot(bus.arprot),
        .arvalid(bus.arvalid),.arready(bus.arready),
        .rdata(bus.rdata),.rresp(bus.rresp),
        .rvalid(bus.rvalid),.rready(bus.rready)
    );

    // ================================================================== //
    //  Shared FIFO storage — flat arrays, no class tasks
    //  Two FIFOs: req (seq→driver) and rsp (driver→seq)
    //  One analysis FIFO: monitor→scoreboard
    // ================================================================== //
    localparam FDEPTH = 64;

    // -- req FIFO (sequence puts, driver gets) --------------------------
    axi4_seq_item req_q  [0:FDEPTH-1];
    int           req_head=0, req_tail=0, req_cnt=0;

    task req_put(axi4_seq_item t);
        req_q[req_tail % FDEPTH] = t;
        req_tail = req_tail+1; req_cnt = req_cnt+1;
    endtask
    task automatic req_get(output axi4_seq_item t);
        wait (req_cnt > 0);
        t = req_q[req_head % FDEPTH];
        req_head = req_head+1; req_cnt = req_cnt-1;
    endtask

    // -- rsp FIFO (driver puts, sequence gets) --------------------------
    axi4_seq_item rsp_q  [0:FDEPTH-1];
    int           rsp_head=0, rsp_tail=0, rsp_cnt=0;

    task rsp_put(axi4_seq_item t);
        rsp_q[rsp_tail % FDEPTH] = t;
        rsp_tail = rsp_tail+1; rsp_cnt = rsp_cnt+1;
    endtask
    task automatic rsp_get(output axi4_seq_item t);
        wait (rsp_cnt > 0);
        t = rsp_q[rsp_head % FDEPTH];
        rsp_head = rsp_head+1; rsp_cnt = rsp_cnt-1;
    endtask

    // -- analysis FIFO (monitor puts, scoreboard gets) ------------------
    axi4_seq_item ana_q  [0:FDEPTH-1];
    int           ana_head=0, ana_tail=0, ana_cnt=0;

    task ana_put(axi4_seq_item t);
        ana_q[ana_tail % FDEPTH] = t;
        ana_tail = ana_tail+1; ana_cnt = ana_cnt+1;
    endtask
    task automatic ana_get(output axi4_seq_item t);
        wait (ana_cnt > 0);
        t = ana_q[ana_head % FDEPTH];
        ana_head = ana_head+1; ana_cnt = ana_cnt-1;
    endtask

    // ================================================================== //
    //  Sequence helper: blocking send — puts to req, waits for rsp
    // ================================================================== //
    task automatic seq_send(axi4_seq_item tr);
        req_put(tr);
        rsp_get(tr);
    endtask

    task automatic seq_write(logic [31:0] addr, logic [31:0] data,
                              logic [3:0] strb = 4'hF);
        axi4_seq_item tr = new();
        tr.op=AXI_WRITE; tr.addr=addr; tr.data=data; tr.strb=strb;
        seq_send(tr);
    endtask

    task automatic seq_read(logic [31:0] addr, output logic [31:0] rdata);
        axi4_seq_item tr = new();
        tr.op=AXI_READ; tr.addr=addr;
        seq_send(tr);
        rdata = tr.rdata;
    endtask

    // ================================================================== //
    //  Driver
    // ================================================================== //
    task automatic do_write(axi4_seq_item tr);
        @(posedge aclk);
        bus.awaddr<=tr.addr; bus.awvalid<=1;
        bus.wdata <=tr.data; bus.wstrb  <=tr.strb; bus.wvalid<=1;
        @(posedge aclk);
        while (!bus.awready) @(posedge aclk);
        bus.awvalid<=0;
        while (!bus.wready)  @(posedge aclk);
        bus.wvalid<=0;
        bus.bready<=1;
        while (!bus.bvalid)  @(posedge aclk);
        tr.resp = bus.bresp;
        @(posedge aclk); bus.bready<=0;
        $display("[DRV] WRITE addr=0x%08h data=0x%08h resp=%0b",tr.addr,tr.data,tr.resp);
    endtask

    task automatic do_read(axi4_seq_item tr);
        @(posedge aclk);
        bus.araddr<=tr.addr; bus.arvalid<=1;
        @(posedge aclk);
        while (!bus.arready) @(posedge aclk);
        bus.arvalid<=0;
        bus.rready<=1;
        while (!bus.rvalid)  @(posedge aclk);
        tr.rdata=bus.rdata; tr.resp=bus.rresp;
        @(posedge aclk); bus.rready<=0;
        $display("[DRV] READ  addr=0x%08h rdata=0x%08h resp=%0b",tr.addr,tr.rdata,tr.resp);
    endtask

    task automatic driver_run();
        bus.awvalid<=0; bus.wvalid<=0; bus.bready<=0;
        bus.arvalid<=0; bus.rready<=0; bus.awprot<=0;
        bus.arprot<=0;  bus.awaddr<=0; bus.araddr<=0;
        bus.wdata<=0;   bus.wstrb<=4'hF;
        wait (aresetn===1'b1); @(posedge aclk);
        forever begin
            axi4_seq_item tr;
            req_get(tr);
            if (tr.op==AXI_WRITE) do_write(tr);
            else                  do_read(tr);
            rsp_put(tr);
        end
    endtask

    // ================================================================== //
    //  Monitor
    // ================================================================== //
    task automatic monitor_writes();
        forever begin
            axi4_seq_item tr = new();
            tr.op = AXI_WRITE;
            while (!(bus.awvalid && bus.awready)) @(posedge aclk);
            tr.addr = bus.awaddr;
            while (!(bus.wvalid  && bus.wready))  @(posedge aclk);
            tr.data=bus.wdata; tr.strb=bus.wstrb;
            while (!(bus.bvalid  && bus.bready))  @(posedge aclk);
            tr.resp = bus.bresp;
            ana_put(tr);
        end
    endtask

    task automatic monitor_reads();
        forever begin
            axi4_seq_item tr = new();
            tr.op = AXI_READ;
            while (!(bus.arvalid && bus.arready)) @(posedge aclk);
            tr.addr = bus.araddr;
            while (!(bus.rvalid  && bus.rready))  @(posedge aclk);
            tr.rdata=bus.rdata; tr.resp=bus.rresp;
            ana_put(tr);
        end
    endtask

    // ================================================================== //
    //  Scoreboard
    // ================================================================== //
    int        sb_pass = 0;
    int        sb_fail = 0;
    reg [31:0] sb_mem  [0:255];

    task automatic scoreboard_run();
        integer i, idx, b;
        reg [31:0] exp_val;
        axi4_seq_item tr;
        for (i=0;i<256;i=i+1) sb_mem[i]=0;
        forever begin
            ana_get(tr);
            idx = (tr.addr >> 2) % 256;
            if (tr.op==AXI_WRITE) begin
                for (b=0;b<4;b=b+1)
                    if (tr.strb[b]) sb_mem[idx][b*8+:8]=tr.data[b*8+:8];
                if (tr.resp!==2'b00) begin
                    $display("[SB] FAIL WRITE resp=%0h addr=0x%08h",tr.resp,tr.addr);
                    sb_fail=sb_fail+1;
                end else begin
                    $display("[SB] PASS WRITE addr=0x%08h data=0x%08h",tr.addr,tr.data);
                    sb_pass=sb_pass+1;
                end
            end else begin
                exp_val = sb_mem[idx];
                if (tr.rdata!==exp_val) begin
                    $display("[SB] FAIL READ addr=0x%08h exp=0x%08h got=0x%08h",
                              tr.addr,exp_val,tr.rdata);
                    sb_fail=sb_fail+1;
                end else begin
                    $display("[SB] PASS READ addr=0x%08h data=0x%08h",tr.addr,tr.rdata);
                    sb_pass=sb_pass+1;
                end
            end
        end
    endtask

    task automatic scoreboard_report();
        $display("========================================");
        $display("[SB] PASS=%0d  FAIL=%0d",sb_pass,sb_fail);
        if (sb_fail==0) $display("[SB] *** TEST PASSED ***");
        else            $display("[SB] *** TEST FAILED ***");
        $display("========================================");
    endtask

    // ================================================================== //
    //  Coverage (simple counters)
    // ================================================================== //
    int cov_wr=0, cov_rd=0;
    task coverage_report();
        $display("[COV] writes=%0d  reads=%0d",cov_wr,cov_rd);
    endtask

    // ================================================================== //
    //  Test sequences
    // ================================================================== //
    task automatic test_write();
        integer i;
        $display("[TEST] axi4_write_test start");
        for (i=0;i<8;i=i+1) begin
            seq_write(((i*4)%32'h400), $urandom());
            cov_wr=cov_wr+1;
        end
        $display("[TEST] axi4_write_test done");
    endtask

    task automatic test_read();
        integer i; logic [31:0] rdata;
        $display("[TEST] axi4_read_test start");
        for (i=0;i<8;i=i+1) begin
            seq_read(((i*4)%32'h400), rdata);
            cov_rd=cov_rd+1;
        end
        $display("[TEST] axi4_read_test done");
    endtask

    task automatic test_rw();
        integer i;
        logic [31:0] rdata, addr, wdata;
        $display("[TEST] axi4_rw_test start");
        for (i=0;i<8;i=i+1) begin
            addr=((i*4)%32'h400); wdata=$urandom();
            seq_write(addr,wdata); cov_wr=cov_wr+1;
            seq_read(addr,rdata);  cov_rd=cov_rd+1;
            if (rdata!==wdata)
                $display("[TEST] MISMATCH addr=0x%08h wr=0x%08h rd=0x%08h",
                          addr,wdata,rdata);
        end
        $display("[TEST] axi4_rw_test done");
    endtask

    task automatic test_stress();
        integer i;
        logic [31:0] dummy;
        $display("[TEST] axi4_stress_test start (32 txns)");
        for (i=0;i<32;i=i+1) begin
            if ($urandom_range(0,1)==0) begin
                seq_write({$urandom_range(0,255),2'b00},$urandom(),
                           $urandom_range(1,15));
                cov_wr=cov_wr+1;
            end else begin
                seq_read({$urandom_range(0,255),2'b00},dummy);
                cov_rd=cov_rd+1;
            end
        end
        $display("[TEST] axi4_stress_test done");
    endtask

    task automatic test_error();
        logic [31:0] rdata;
        $display("[TEST] axi4_error_test start");
        seq_write(32'hFFFF_FFFC,32'hDEAD_BEEF); cov_wr=cov_wr+1;
        seq_read (32'hFFFF_FFFC,rdata);          cov_rd=cov_rd+1;
        $display("[TEST] axi4_error_test done rdata=0x%08h",rdata);
    endtask

    task automatic test_wr_rd_chk();
        logic [31:0] rdata;
        $display("[TEST] axi4_wr_rd_chk_test start");
        seq_write(32'h00,32'hDEAD_BEEF,4'hF); cov_wr=cov_wr+1;
        seq_write(32'h00,32'hCAFE_0000,4'hC); cov_wr=cov_wr+1;
        seq_read (32'h00,rdata);               cov_rd=cov_rd+1;
        if (rdata!==32'hCAFE_BEEF)
            $display("[TEST] STROBE FAIL got=0x%08h exp=0xCAFEBEEF",rdata);
        else
            $display("[TEST] STROBE PASS rdata=0x%08h",rdata);
        $display("[TEST] axi4_wr_rd_chk_test done");
    endtask

    // ================================================================== //
    //  Main
    // ================================================================== //
    initial begin
        $dumpfile("axi4_tb_top.vcd");
        $dumpvars(0, axi4_tb_top);

        wait (aresetn===1'b1); repeat(2) @(posedge aclk);

        fork
            driver_run();
            monitor_writes();
            monitor_reads();
            scoreboard_run();
        join_none

`ifdef TEST_axi4_write_test
        test_write();
`elsif TEST_axi4_read_test
        test_read();
`elsif TEST_axi4_rw_test
        test_rw();
`elsif TEST_axi4_stress_test
        test_stress();
`elsif TEST_axi4_error_test
        test_error();
`elsif TEST_axi4_wr_rd_chk_test
        test_wr_rd_chk();
`else
        test_write();
        test_read();
        test_rw();
        test_stress();
        test_wr_rd_chk();
`endif

        repeat(20) @(posedge aclk);
        scoreboard_report();
        coverage_report();
        $finish;
    end

    initial begin #500000; $display("[TB] TIMEOUT"); $finish; end

endmodule
