// SPI slave dla Nexys 4 DDR: wymiana 16-bajtowych ramek z STM32 (master).
// Tryb 0 (CPOL = 0, CPHA = 0), bajt starszy pierwszy, 128 bitow na transakcje (CS niski przez 128 taktow SCLK).
//
// MISO (FPGA -> STM32), 16 bajtow:
//   0: 0x5A | 1: licznik krokow obiektu (mod 256) | 2-3: v_acc sfix16_En11 | 4-5: v_car ufix16_En10
//   6-7: w_f ufix16_En8 | 8-9: mu_f sfix16_En14 | 10-11: w_r ufix16_En8 | 12-13: mu_r sfix16_En14
//   14: CRC8 bajtow 0..13 | 15: 0x00
// MOSI (STM32 -> FPGA), 16 bajtow:
//   0: 0xA5 | 1: nr sekwencji | 2-3: TB_f ufix16_En3 | 4-5: TB_r ufix16_En3 | 6: CRC8 bajtow 0..5 | 7..15: 0x00
//
// Migawka: przy kazdym snap_en (impuls ce_out obiektu) modul zapamietuje najnowsze wyjscia obiektu.
// Przy opadnieciu CS migawka jest kopiowana do rejestru przesuwnego, wiec STM32 zawsze dostaje spojna, najswiezsza ramke.
// Wejscia SCLK/CS/MOSI sa synchronizowane do zegara clk (100 MHz); SCLK nie jest zegarem logiki.
// Opoznienie MISO wzgledem opadajacego zbocza SCLK to ok. 3-4 takty clk (30-40 ns), wiec zalecany SCLK <= 5 MHz.
`timescale 1ns/1ps
module spi_slave #(
    parameter [22:0] TIMEOUT_CLKS = 23'd5_000_000    // 50 ms przy 100 MHz
)(
    input  wire        clk,
    input  wire        rst,
    // linie SPI
    input  wire        sclk,
    input  wire        cs_n,
    input  wire        mosi,
    output wire        miso,
    // wyjscia obiektu (waznie, gdy snap_en = 1)
    input  wire        snap_en,
    input  wire [15:0] v_acc,
    input  wire [15:0] v_car,
    input  wire [15:0] w_f,
    input  wire [15:0] mu_f,
    input  wire [15:0] w_r,
    input  wire [15:0] mu_r,
    // odebrane momenty
    output reg  [15:0] tb_f = 16'd0,
    output reg  [15:0] tb_r = 16'd0,
    output reg         tb_valid = 1'b0,              // 1 po pierwszej poprawnej ramce
    // diagnostyka
    output reg  [15:0] rx_cnt  = 16'd0,              // poprawne ramki
    output reg  [15:0] err_cnt = 16'd0,              // bledne ramki (naglowek, CRC, dlugosc)
    output wire        timeout,                      // brak poprawnej ramki dluzej niz TIMEOUT_CLKS
    output wire        busy                          // trwa transakcja (CS aktywny)
);
    // ---- CRC-8 (poly 0x07, init 0), bajt 0 = najstarsze bity wektora ----
    function [7:0] crc8_14;
        input [111:0] d;
        integer i, k;
        reg [7:0] c;
        begin
            c = 8'h00;
            for (i = 13; i >= 0; i = i - 1) begin
                c = c ^ d[8*i +: 8];
                for (k = 0; k < 8; k = k + 1)
                    c = c[7] ? ((c << 1) ^ 8'h07) : (c << 1);
            end
            crc8_14 = c;
        end
    endfunction

    function [7:0] crc8_6;
        input [47:0] d;
        integer i, k;
        reg [7:0] c;
        begin
            c = 8'h00;
            for (i = 5; i >= 0; i = i - 1) begin
                c = c ^ d[8*i +: 8];
                for (k = 0; k < 8; k = k + 1)
                    c = c[7] ? ((c << 1) ^ 8'h07) : (c << 1);
            end
            crc8_6 = c;
        end
    endfunction

    // ---- synchronizacja wejsc i wykrywanie zboczy ----
    reg [2:0] sclk_s = 3'b000;
    reg [2:0] cs_s   = 3'b111;
    reg [1:0] mosi_s = 2'b00;
    always @(posedge clk) begin
        sclk_s <= {sclk_s[1:0], sclk};
        cs_s   <= {cs_s[1:0],   cs_n};
        mosi_s <= {mosi_s[0],   mosi};
    end
    wire sclk_rise = (sclk_s[2:1] == 2'b01);
    wire sclk_fall = (sclk_s[2:1] == 2'b10);
    wire cs_fall   = (cs_s[2:1]   == 2'b10);
    wire cs_rise   = (cs_s[2:1]   == 2'b01);
    wire cs_active = ~cs_s[1];
    assign busy = cs_active;

    // ---- migawka: najnowsza kompletna ramka MISO ----
    reg  [7:0]   seq        = 8'd0;
    reg  [127:0] snap_frame = 128'd0;
    wire [111:0] body = {8'h5A, seq, v_acc, v_car, w_f, mu_f, w_r, mu_r};
    always @(posedge clk) begin
        if (rst) begin
            seq        <= 8'd0;
            snap_frame <= 128'd0;
        end else if (snap_en) begin
            snap_frame <= {body, crc8_14(body), 8'h00};
            seq        <= seq + 8'd1;
        end
    end

    // ---- transakcja SPI ----
    reg [127:0] tx_sh   = 128'd0;
    reg [127:0] rx_sh   = 128'd0;
    reg [7:0]   bit_cnt = 8'd0;                        // liczba zboczy narastajacych (nasyca sie na 255)
    always @(posedge clk) begin
        if (rst) begin
            tx_sh   <= 128'd0;
            rx_sh   <= 128'd0;
            bit_cnt <= 8'd0;
        end else if (cs_fall) begin
            tx_sh   <= snap_frame;
            bit_cnt <= 8'd0;
        end else if (cs_active) begin
            if (sclk_rise) begin
                rx_sh <= {rx_sh[126:0], mosi_s[1]};
                if (bit_cnt != 8'hFF) bit_cnt <= bit_cnt + 8'd1;
            end
            if (sclk_fall) tx_sh <= {tx_sh[126:0], 1'b0};   // nastepny bit na MISO
        end
    end
    assign miso = cs_active ? tx_sh[127] : 1'b0;

    // ---- koniec transakcji: sprawdzenie i zastosowanie ----
    wire [47:0] rx_body  = rx_sh[127:80];
    wire        frame_ok = (bit_cnt == 8'd128) && (rx_sh[127:120] == 8'hA5) &&
                           (rx_sh[79:72] == crc8_6(rx_body));
    always @(posedge clk) begin
        if (rst) begin
            tb_f <= 16'd0; tb_r <= 16'd0; tb_valid <= 1'b0;
            rx_cnt <= 16'd0; err_cnt <= 16'd0;
        end else if (cs_rise) begin
            if (frame_ok) begin
                tb_f     <= rx_sh[111:96];
                tb_r     <= rx_sh[95:80];
                tb_valid <= 1'b1;
                rx_cnt   <= rx_cnt + 16'd1;
            end else begin
                err_cnt  <= err_cnt + 16'd1;
            end
        end
    end

    // ---- timeout ----
    reg [22:0] to_cnt = 23'd0;
    always @(posedge clk) begin
        if (rst || (cs_rise && frame_ok)) to_cnt <= 23'd0;
        else if (to_cnt != TIMEOUT_CLKS)  to_cnt <= to_cnt + 23'd1;
    end
    assign timeout = (to_cnt == TIMEOUT_CLKS);
endmodule
