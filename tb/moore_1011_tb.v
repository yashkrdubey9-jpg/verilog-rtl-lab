`timescale 1ns/1ps

module moore_1011_tb;
    reg  clk = 0;
    reg  rst_n = 0;
    reg  din = 0;
    wire detected;

    integer errors = 0;

    moore_1011 dut (
        .clk(clk),
        .rst_n(rst_n),
        .din(din),
        .detected(detected)
    );

    always #5 clk = ~clk;

    task automatic step_bit(input bit b, input bit exp_after);
        begin
            din = b;
            @(posedge clk);
            #1;
            if (detected !== exp_after) begin
                $display("FAIL t=%0t: din=%b detected=%b (expected %b)",
                         $time, din, detected, exp_after);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, moore_1011_tb);

        repeat (2) @(posedge clk);
        #1;
        rst_n = 1;

        step_bit(1, 0); // S1
        step_bit(0, 0); // S10
        step_bit(1, 0); // S101
        step_bit(1, 1); // S1011
        step_bit(0, 0); // S10
        step_bit(1, 0); // S101
        step_bit(1, 1); // S1011
        step_bit(0, 0); // S10

        if (errors == 0)
            $display("PASS: moore_1011");
        else
            $display("FAIL: %0d errors", errors);

        $finish;
    end
endmodule
