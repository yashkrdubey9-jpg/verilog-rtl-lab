`timescale 1ns/1ps

module axi_lite_reg_file #(
    parameter ADDR_WIDTH = 4,
    parameter DATA_WIDTH = 32
) (
    input  wire                    clk,
    input  wire                    rst_n,

    // Write address channel
    input  wire [ADDR_WIDTH-1:0]   s_axil_awaddr,
    input  wire                    s_axil_awvalid,
    output reg                     s_axil_awready,

    // Write data channel
    input  wire [DATA_WIDTH-1:0]   s_axil_wdata,
    input  wire [DATA_WIDTH/8-1:0] s_axil_wstrb,
    input  wire                    s_axil_wvalid,
    output reg                     s_axil_wready,

    // Write response channel
    output reg  [1:0]              s_axil_bresp,
    output reg                     s_axil_bvalid,
    input  wire                    s_axil_bready,

    // Read address channel
    input  wire [ADDR_WIDTH-1:0]   s_axil_araddr,
    input  wire                    s_axil_arvalid,
    output reg                     s_axil_arready,

    // Read data channel
    output reg  [DATA_WIDTH-1:0]   s_axil_rdata,
    output reg  [1:0]              s_axil_rresp,
    output reg                     s_axil_rvalid,
    input  wire                    s_axil_rready,

    // Exposed control/status registers
    output reg  [DATA_WIDTH-1:0]   reg_ctrl,
    input  wire [DATA_WIDTH-1:0]   reg_status
);
    localparam [1:0] RESP_OKAY = 2'b00;
    localparam integer NUM_BYTES = DATA_WIDTH / 8;

    reg [DATA_WIDTH-1:0] reg_scratch;
    reg [ADDR_WIDTH-1:0] aw_addr_q;
    reg                  aw_done_q;
    reg [DATA_WIDTH-1:0] w_data_q;
    reg [NUM_BYTES-1:0]  w_strb_q;
    reg                  w_done_q;

    wire _unused_ok = &{1'b0, s_axil_araddr[1:0], aw_addr_q[1:0], 1'b0};

    // Write channel FSM
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s_axil_awready <= 1'b0;
            s_axil_wready  <= 1'b0;
            s_axil_bvalid  <= 1'b0;
            s_axil_bresp   <= RESP_OKAY;
            aw_addr_q      <= {ADDR_WIDTH{1'b0}};
            aw_done_q      <= 1'b0;
            w_data_q       <= {DATA_WIDTH{1'b0}};
            w_strb_q       <= {NUM_BYTES{1'b0}};
            w_done_q       <= 1'b0;
            reg_ctrl       <= {DATA_WIDTH{1'b0}};
            reg_scratch    <= {DATA_WIDTH{1'b0}};
        end else begin
            // Accept AW
            if (!aw_done_q && !s_axil_bvalid) begin
                s_axil_awready <= 1'b1;
                if (s_axil_awvalid && s_axil_awready) begin
                    aw_addr_q      <= s_axil_awaddr;
                    aw_done_q      <= 1'b1;
                    s_axil_awready <= 1'b0;
                end
            end else begin
                s_axil_awready <= 1'b0;
            end

            // Accept W
            if (!w_done_q && !s_axil_bvalid) begin
                s_axil_wready <= 1'b1;
                if (s_axil_wvalid && s_axil_wready) begin
                    w_data_q      <= s_axil_wdata;
                    w_strb_q      <= s_axil_wstrb;
                    w_done_q      <= 1'b1;
                    s_axil_wready <= 1'b0;
                end
            end else begin
                s_axil_wready <= 1'b0;
            end

            // Commit write once both AW and W are latched
            if (aw_done_q && w_done_q && !s_axil_bvalid) begin
                if (aw_addr_q[3:2] == 2'd0) begin
                    if (w_strb_q[0]) reg_ctrl[7:0]   <= w_data_q[7:0];
                    if (w_strb_q[1]) reg_ctrl[15:8]  <= w_data_q[15:8];
                    if (w_strb_q[2]) reg_ctrl[23:16] <= w_data_q[23:16];
                    if (w_strb_q[3]) reg_ctrl[31:24] <= w_data_q[31:24];
                end else if (aw_addr_q[3:2] == 2'd2) begin
                    if (w_strb_q[0]) reg_scratch[7:0]   <= w_data_q[7:0];
                    if (w_strb_q[1]) reg_scratch[15:8]  <= w_data_q[15:8];
                    if (w_strb_q[2]) reg_scratch[23:16] <= w_data_q[23:16];
                    if (w_strb_q[3]) reg_scratch[31:24] <= w_data_q[31:24];
                end
                s_axil_bresp  <= RESP_OKAY;
                s_axil_bvalid <= 1'b1;
                aw_done_q     <= 1'b0;
                w_done_q      <= 1'b0;
            end else if (s_axil_bvalid && s_axil_bready) begin
                s_axil_bvalid <= 1'b0;
            end
        end
    end

    // Read channel
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s_axil_arready <= 1'b0;
            s_axil_rdata   <= {DATA_WIDTH{1'b0}};
            s_axil_rresp   <= RESP_OKAY;
            s_axil_rvalid  <= 1'b0;
        end else begin
            if (!s_axil_rvalid) begin
                s_axil_arready <= 1'b1;
                if (s_axil_arvalid && s_axil_arready) begin
                    case (s_axil_araddr[3:2])
                        2'd0:    s_axil_rdata <= reg_ctrl;
                        2'd1:    s_axil_rdata <= reg_status;
                        2'd2:    s_axil_rdata <= reg_scratch;
                        default: s_axil_rdata <= {DATA_WIDTH{1'b0}};
                    endcase
                    s_axil_rresp   <= RESP_OKAY;
                    s_axil_rvalid  <= 1'b1;
                    s_axil_arready <= 1'b0;
                end
            end else begin
                s_axil_arready <= 1'b0;
                if (s_axil_rready) begin
                    s_axil_rvalid <= 1'b0;
                end
            end
        end
    end
endmodule
