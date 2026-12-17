// Testbench slave'a SPI. Bajty wzorcowe pochodza z kodeka MATLAB (spi_ramka\test_ramka.m).
`timescale 1ns/1ps
module tb_spi_slave;
    reg clk = 1'b0;
    always #5 clk = ~clk;                               // 100 MHz

    reg        rst = 1'b1;
    reg        sclk = 1'b0, cs_n = 1'b1, mosi = 1'b0;
    wire       miso;
    reg        snap_en = 1'b0;
    reg [15:0] v_acc = 16'hA4CD, v_car = 16'h6800, w_f = 16'h5000;
    reg [15:0] mu_f  = 16'h4AE1, w_r   = 16'h4E00, mu_r = 16'h499A;
    wire [15:0] tb_f, tb_r, rx_cnt, err_cnt;
    wire        tb_valid, timeout, busy;

    spi_slave #(.TIMEOUT_CLKS(23'd3000)) dut (
        .clk(clk), .rst(rst), .sclk(sclk), .cs_n(cs_n), .mosi(mosi), .miso(miso),
        .snap_en(snap_en), .v_acc(v_acc), .v_car(v_car), .w_f(w_f), .mu_f(mu_f), .w_r(w_r), .mu_r(mu_r),
        .tb_f(tb_f), .tb_r(tb_r), .tb_valid(tb_valid), .rx_cnt(rx_cnt), .err_cnt(err_cnt),
        .timeout(timeout), .busy(busy));

    integer errors = 0;
    reg [127:0] rx;

    // wzorce z kodeka MATLAB
    localparam [127:0] MISO7 = 128'h5A07_A4CD_6800_5000_4AE1_4E00_499A_4800;
    localparam [127:0] MISO8 = 128'h5A08_A4CD_6800_5000_4AE1_4E00_499A_1100;
    localparam [127:0] MOSI7 = 128'hA507_8C00_2990_4000_0000_0000_0000_0000;
    localparam [127:0] MOSI8 = 128'hA508_8C00_2990_7000_0000_0000_0000_0000;

    // niezalezna implementacja CRC-8 po stronie testbencha (bajt 0 = data[127:120])
    function [7:0] crc8_tb;
        input [127:0] data;
        input integer nbytes;
        integer i, k;
        reg [7:0] c;
        begin
            c = 8'h00;
            for (i = 0; i < nbytes; i = i + 1) begin
                c = c ^ data[127 - 8*i -: 8];
                for (k = 0; k < 8; k = k + 1)
                    c = c[7] ? ((c << 1) ^ 8'h07) : (c << 1);
            end
            crc8_tb = c;
        end
    endfunction

    function [127:0] mosi_frame;
        input [7:0] seqv;
        input [15:0] f, r;
        begin
            mosi_frame = {8'hA5, seqv, f, r, crc8_tb({8'hA5, seqv, f, r, 80'd0}, 6), 72'd0};
        end
    endfunction

    task check;
        input cond;
        input [8*64-1:0] msg;
        begin
            if (cond) $display("  OK    %0s", msg);
            else begin $display("  BLAD  %0s", msg); errors = errors + 1; end
        end
    endtask

    task pulse_snap;
        begin
            @(posedge clk); snap_en = 1'b1;
            @(posedge clk); snap_en = 1'b0;
            repeat (10) @(posedge clk);
        end
    endtask

    // master SPI tryb 0: MOSI zmienia sie przy niskim SCLK, master probkuje MISO na zboczu narastajacym
    task spi_xfer;
        input [127:0] tx;
        input integer nbits;
        input integer half_ns;
        output [127:0] rxd;
        integer i;
        begin
            rxd = 128'd0;
            cs_n = 1'b0;
            #(half_ns);
            for (i = 0; i < nbits; i = i + 1) begin
                mosi = tx[127 - i];
                #(half_ns);
                sclk = 1'b1;
                rxd[127 - i] = miso;
                #(half_ns);
                sclk = 1'b0;
            end
            #(half_ns);
            cs_n = 1'b1;
            mosi = 1'b0;
            repeat (12) @(posedge clk);
        end
    endtask

    initial begin
        $display("=== test spi_slave ===");
        repeat (10) @(posedge clk);
        rst = 1'b0;
        repeat (5) @(posedge clk);

        // wzorce spojne z kodekiem
        check(crc8_tb(MISO7, 14) == 8'h48, "wzorzec MISO nr 7: CRC 0x48");
        check(crc8_tb(MISO8, 14) == 8'h11, "wzorzec MISO nr 8: CRC 0x11");
        check(crc8_tb(MOSI7, 6)  == 8'h40, "wzorzec MOSI nr 7: CRC 0x40");
        check(crc8_tb(MOSI8, 6)  == 8'h70, "wzorzec MOSI nr 8: CRC 0x70");

        // 8 migawek: licznik 0..7, ostatnia ma numer 7
        repeat (8) pulse_snap;

        $display("T1: transakcja nr 7, SCLK 2 MHz");
        spi_xfer(MOSI7, 128, 250, rx);
        check(rx == MISO7, "MISO = ramka z kodeka (nr 7)");
        check(tb_f == 16'h8C00 && tb_r == 16'h2990, "TB_f = 0x8C00, TB_r = 0x2990");
        check(rx_cnt == 1 && err_cnt == 0, "rx_cnt = 1, err_cnt = 0");
        check(tb_valid == 1'b1, "tb_valid = 1");

        $display("T2: kolejna migawka, transakcja nr 8, SCLK 5 MHz");
        pulse_snap;
        spi_xfer(MOSI8, 128, 100, rx);
        check(rx == MISO8, "MISO = ramka z kodeka (nr 8)");
        check(rx_cnt == 2 && err_cnt == 0, "rx_cnt = 2, err_cnt = 0");

        $display("T3: zla suma CRC w ramce MOSI");
        spi_xfer({MOSI7[127:80], 8'h41, MOSI7[71:0]}, 128, 100, rx);
        check(err_cnt == 1 && rx_cnt == 2, "err_cnt = 1, rx_cnt bez zmian");
        check(tb_f == 16'h8C00 && tb_r == 16'h2990, "TB bez zmian po blednej ramce");

        $display("T4: nowe wartosci momentu");
        spi_xfer(mosi_frame(8'h09, 16'h1234, 16'h5678), 128, 100, rx);
        check(tb_f == 16'h1234 && tb_r == 16'h5678, "TB_f = 0x1234, TB_r = 0x5678");
        check(rx_cnt == 3 && err_cnt == 1, "rx_cnt = 3, err_cnt = 1");

        $display("T5: przerwana transakcja (64 bity)");
        spi_xfer(MOSI7, 64, 100, rx);
        check(err_cnt == 2 && rx_cnt == 3, "err_cnt = 2, rx_cnt bez zmian");
        check(tb_f == 16'h1234, "TB bez zmian po przerwanej transakcji");

        $display("T6: zly naglowek");
        spi_xfer({8'hA4, MOSI7[119:0]}, 128, 100, rx);
        check(err_cnt == 3, "err_cnt = 3 (zly naglowek)");

        $display("T7: timeout (3000 taktow)");
        spi_xfer(mosi_frame(8'h09, 16'h1234, 16'h5678), 128, 100, rx);       // swieza poprawna ramka
        check(timeout == 1'b0, "timeout = 0 tuz po poprawnej ramce");
        repeat (3100) @(posedge clk);
        check(timeout == 1'b1, "timeout = 1 po braku poprawnej ramki");
        spi_xfer(mosi_frame(8'h0A, 16'h0010, 16'h0020), 128, 100, rx);
        check(timeout == 1'b0 && tb_f == 16'h0010, "poprawna ramka zeruje timeout i aktualizuje TB");

        $display("T8: nowa migawka widoczna w nastepnej transakcji");
        v_car = 16'h1234;
        pulse_snap;
        spi_xfer(mosi_frame(8'h0B, 16'h0001, 16'h0002), 128, 100, rx);
        check(rx[95:80] == 16'h1234 && rx[127:120] == 8'h5A, "MISO niesie nowe v_car = 0x1234 (bajty 4-5)");
        check(rx[15:8] == crc8_tb(rx, 14), "CRC ramki MISO poprawne (liczone niezaleznie)");

        $display("T9 (informacyjnie): SCLK 10 MHz, polowa okresu 50 ns");
        spi_xfer(mosi_frame(8'h0C, 16'h0003, 16'h0004), 128, 50, rx);
        $display("  info  MISO przy 10 MHz %0s (rx = %h)", (rx[127:120] == 8'h5A && rx[15:8] == crc8_tb(rx, 14)) ? "poprawne" : "NIEPOPRAWNE", rx);

        $display("=== koniec: %0d bledow ===", errors);
        if (errors == 0) $display("WYNIK: PASS"); else $display("WYNIK: FAIL");
        $finish;
    end
endmodule
