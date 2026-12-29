`timescale 1ns/1ps

module axi_lite_reg_file_tb;
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 32;

    reg                   clk = 1'b0;
    reg                   rst_n;
    reg  [ADDR_WIDTH-1:0]  awaddr;
    reg                   awvalid;
    wire                  awready;
    reg  [DATA_WIDTH-1:0]  wdata;
    reg  [3:0]            wstrb;
    reg                   wvalid;
    wire                  wready;
    wire [1:0]            bresp;
    wire                  bvalid;
    reg                   bready;
    reg  [ADDR_WIDTH-1:0]  araddr;
    reg                   arvalid;
    wire                  arready;
    wire [DATA_WIDTH-1:0]  rdata;
    wire [1:0]            rresp;
    wire                  rvalid;
    reg                   rready;
    wire [DATA_WIDTH-1:0]  reg_ctrl;
    reg  [DATA_WIDTH-1:0]  reg_status;

    integer pass_cnt = 0;
    integer fail_cnt = 0;
    reg [DATA_WIDTH-1:0] read_val;

    always #5 clk = ~clk;

    axi_lite_reg_file #(.ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)) dut (
        .clk(clk), .rst_n(rst_n),
        .s_axil_awaddr(awaddr), .s_axil_awvalid(awvalid), .s_axil_awready(awready),
        .s_axil_wdata(wdata), .s_axil_wstrb(wstrb), .s_axil_wvalid(wvalid), .s_axil_wready(wready),
        .s_axil_bresp(bresp), .s_axil_bvalid(bvalid), .s_axil_bready(bready),
        .s_axil_araddr(araddr), .s_axil_arvalid(arvalid), .s_axil_arready(arready),
        .s_axil_rdata(rdata), .s_axil_rresp(rresp), .s_axil_rvalid(rvalid), .s_axil_rready(rready),
        .reg_ctrl(reg_ctrl), .reg_status(reg_status)
    );

    task axi_write(input [3:0] addr, input [31:0] data, input [3:0] strb);
        begin
            @(posedge clk);
            awaddr <= addr; awvalid <= 1'b1;
            wdata  <= data; wstrb <= strb; wvalid <= 1'b1;
            bready <= 1'b1;
            wait (awready && wready);
            @(posedge clk);
            awvalid <= 1'b0; wvalid <= 1'b0;
            wait (bvalid);
            if (bresp !== 2'b00) begin
                $display("FAIL: non-OKAY bresp %b", bresp);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk);
            bready <= 1'b0;
        end
    endtask

    task axi_read(input [3:0] addr, output [31:0] data);
        begin
            @(posedge clk);
            araddr <= addr; arvalid <= 1'b1; rready <= 1'b1;
            wait (arready);
            @(posedge clk);
            arvalid <= 1'b0;
            wait (rvalid);
            data = rdata;
            if (rresp !== 2'b00) begin
                $display("FAIL: non-OKAY rresp %b", rresp);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk);
            rready <= 1'b0;
        end
    endtask

    initial begin
        rst_n = 1'b0; awaddr = 0; awvalid = 0; wdata = 0; wstrb = 4'hF; wvalid = 0;
        bready = 0; araddr = 0; arvalid = 0; rready = 0; reg_status = 32'hCAFE_0001;
        repeat (3) @(posedge clk);
        rst_n = 1'b1;

        axi_write(4'h0, 32'hA5A5_1234, 4'hF);
        axi_read(4'h0, read_val);
        if (read_val === 32'hA5A5_1234) pass_cnt = pass_cnt + 1; else fail_cnt = fail_cnt + 1;

        // Byte strobe check on scratch (0x8)
        axi_write(4'h8, 32'h1122_3344, 4'hF);
        axi_write(4'h8, 32'h00FF_0000, 4'h4);
        axi_read(4'h8, read_val);
        if (read_val === 32'h11FF_3344) pass_cnt = pass_cnt + 1; else fail_cnt = fail_cnt + 1;

        // Read-only status (0x4) ignores writes
        axi_write(4'h4, 32'hDEAD_BEEF, 4'hF);
        axi_read(4'h4, read_val);
        if (read_val === 32'hCAFE_0001) pass_cnt = pass_cnt + 1; else fail_cnt = fail_cnt + 1;

        $display("SUMMARY: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        if (fail_cnt != 0) $fatal(1, "AXI-Lite tests failed");
        $finish;
    end
endmodule
