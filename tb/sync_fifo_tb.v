`timescale 1ns/1ps

module sync_fifo_tb;
    localparam integer DATA_W = 8;
    localparam integer DEPTH  = 4;

    reg               clk = 0;
    reg               rst_n = 0;
    reg               wr_en = 0;
    reg  [DATA_W-1:0] din = 0;
    reg               rd_en = 0;
    wire [DATA_W-1:0] dout;
    wire              full;
    wire              empty;
    wire [2:0]        count;

    reg [DATA_W-1:0] ref_q[$];
    integer errors = 0;
    integer i;

    sync_fifo #(.DATA_W(DATA_W), .DEPTH(DEPTH)) dut (
        .clk(clk), .rst_n(rst_n),
        .wr_en(wr_en), .din(din),
        .rd_en(rd_en), .dout(dout),
        .full(full), .empty(empty), .count(count)
    );

    always #5 clk = ~clk;

    task automatic push_word(input [DATA_W-1:0] v);
        begin
            @(negedge clk);
            wr_en = 1'b1;
            din   = v;
            rd_en = 1'b0;
            @(posedge clk);
            if (!full)
                ref_q.push_back(v);
            @(negedge clk);
            wr_en = 1'b0;
        end
    endtask

    task automatic pop_word;
        reg [DATA_W-1:0] exp;
        begin
            @(negedge clk);
            rd_en = 1'b1;
            wr_en = 1'b0;
            @(posedge clk);
            #1;
            if (!empty && ref_q.size() > 0) begin
                exp = ref_q.pop_front();
                if (dout !== exp) begin
                    $display("FAIL t=%0t: dout=%h exp=%h", $time, dout, exp);
                    errors = errors + 1;
                end
            end
            @(negedge clk);
            rd_en = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, sync_fifo_tb);

        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        // Fill to DEPTH, then try overflow
        for (i = 0; i < DEPTH + 1; i = i + 1)
            push_word(8'hA0 + i[7:0]);

        if (!full) begin
            $display("FAIL: expected full after %0d writes", DEPTH + 1);
            errors = errors + 1;
        end

        // Drain all entries, then try underflow
        for (i = 0; i < DEPTH + 1; i = i + 1)
            pop_word();

        if (!empty) begin
            $display("FAIL: expected empty after drain");
            errors = errors + 1;
        end

        if (errors == 0)
            $display("PASS: sync_fifo");
        else
            $display("FAIL: %0d errors", errors);

        $finish;
    end
endmodule
