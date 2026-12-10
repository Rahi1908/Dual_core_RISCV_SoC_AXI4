`timescale 1ns/1ps
module tb_dual_core;
    
    localparam CLK_HZ = 1_000_000, BAUD = 100_000;
    localparam CPB = CLK_HZ / BAUD;

    reg clk = 0, resetn = 0;
    always #10 clk = ~clk;                         // 50 MHz

    wire uart_tx, trap0, trap1;

    dual_core_top #(
        .CLK_HZ(CLK_HZ), .BAUD(BAUD),
        .RAM_ADDR_WIDTH(14),
        .INIT_FILE("fw/fw.hex")
    ) dut (
        .clk(clk), .resetn(resetn),
        .uart_tx(uart_tx), .trap0(trap0), .trap1(trap1)
    );

    
    reg [7:0] ch; integer i;
    reg [8*64-1:0] line; reg got_pass = 0, got_fail = 0;
    initial begin : rx
        forever begin
            @(negedge uart_tx);
            repeat (CPB/2) @(posedge clk);
            for (i = 0; i < 8; i = i + 1) begin
                repeat (CPB) @(posedge clk);
                ch[i] = uart_tx;
            end
            repeat (CPB) @(posedge clk);
            $write("%c", ch);
            line = {line[8*63-1:0], ch};
            if (line[8*5-1:0] == "PASS\n") got_pass = 1;
            if (line[8*5-1:0] == "FAIL\n") got_fail = 1;
        end
    end

    integer cyc = 0;
    always @(posedge clk) if (resetn) cyc = cyc + 1;

    initial begin
        $dumpfile("dual_core.vcd"); $dumpvars(0, tb_dual_core);
        repeat (5) @(negedge clk); resetn = 1;
        wait (got_pass || got_fail || trap0 || trap1);
        repeat (50) @(posedge clk);
        $display("");
        $display("cycles: %0d   trap0=%b trap1=%b   shared counter in RAM = %0d",
                 cyc, trap0, trap1, dut.ram.mem[2048]);
        if (got_pass && !trap0 && !trap1) $display("DUAL CORE TEST PASSED");
        else                              $display("DUAL CORE TEST FAILED");
        $finish;
    end
    initial begin #50000000; $display("TIMEOUT"); $finish; end
endmodule