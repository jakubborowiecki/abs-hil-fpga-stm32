// Nexys 4 DDR: obiekt (pojazd + opona) z HDL Codera + slave SPI do wymiany ramek z STM32.
// Przelaczniki:
//   SW0 = hamowanie wlaczone (oba hamulce, ten sam moment)   [tylko gdy SW2 = 0]
//   SW1 = moment: 0 = 4000 N*m, 1 = 8000 N*m                  [tylko gdy SW2 = 0]
//   SW2 = zrodlo momentu: 0 = przelaczniki, 1 = SPI (TB_f, TB_r z ramki MOSI od STM32)
// BTNL (P17) = kolejne klikniecia przelaczaja strone wyswietlacza 7-segmentowego:
//   'u' = predkosc pojazdu [m/s] (z jednym miejscem po przecinku)
//   'o' = predkosc katowa kola przedniego [rad/s] (z jednym miejscem po przecinku)
//   'r' = licznik poprawnych ramek SPI (do 4095)
//   'E' = licznik blednych ramek SPI (do 4095)
// LED[5:0]  = predkosc pojazdu v w m/s (czesc calkowita, binarnie)
// LED[13:6] = predkosc katowa kola przedniego w rad/s (czesc calkowita, binarnie)
// LED[14]   = timeout SPI (przy SW2 = 1: brak poprawnej ramki przez ponad 50 ms)
// LED[15]   = tetno: miga 1 Hz, gdy obiekt liczy w czasie rzeczywistym (8192 probki/s)
// CPU RESET = powrot do warunkow poczatkowych (v = 40 m/s)
// SPI (Pmod JA): JA1 = CS, JA2 = MOSI, JA3 = MISO, JA4 = SCLK (tryb 0, 16 bajtow, zalecane SCLK <= 5 MHz)
`timescale 1ns/1ps
module abs_top (
    input  wire        clk100,        // 100 MHz
    input  wire        cpu_resetn,    // przycisk, aktywny niski
    input  wire [3:0]  sw,
    input  wire        btnl,          // BTNL: zmiana strony wyswietlacza
    output wire [15:0] led,
    output wire [6:0]  seg,           // segmenty a..g (CA..CG), aktywne niskie
    output wire        dp,            // kropka dziesietna, aktywna niska
    output wire [7:0]  an,            // wybor cyfry, aktywny niski
    // SPI (slave)
    input  wire        spi_sclk,
    input  wire        spi_cs_n,
    input  wire        spi_mosi,
    output wire        spi_miso
);
    // ---- reset: synchronizacja przycisku, reset obiektu aktywny wysoki ----
    reg [2:0] rst_sr = 3'b000;                         // po zaladowaniu ukladu: reset wlaczony
    always @(posedge clk100) rst_sr <= {rst_sr[1:0], cpu_resetn};
    wire rst = ~rst_sr[2];

    // ---- synchronizacja przelacznikow ----
    reg [1:0] sw0_s = 2'b00, sw1_s = 2'b00, sw2_s = 2'b00;
    always @(posedge clk100) begin
        sw0_s <= {sw0_s[0], sw[0]};
        sw1_s <= {sw1_s[0], sw[1]};
        sw2_s <= {sw2_s[0], sw[2]};
    end

    // ---- generator clock enable: dokladnie 2^21 Hz usrednione z 100 MHz (256 x 8192 Hz) ----
    // Obiekt (HDL Coder, oversampling 256) liczy jedna probke co 256 impulsow clk_enable.
    localparam [31:0] F_CLK = 32'd100_000_000;
    localparam [31:0] F_CE  = 32'd2_097_152;
    reg [31:0] acc = 32'd0;
    reg        ce  = 1'b0;
    wire [31:0] acc_next = acc + F_CE;
    always @(posedge clk100) begin
        if (rst) begin
            acc <= 32'd0;
            ce  <= 1'b0;
        end else if (acc_next >= F_CLK) begin
            acc <= acc_next - F_CLK;
            ce  <= 1'b1;
        end else begin
            acc <= acc_next;
            ce  <= 1'b0;
        end
    end

    // ---- moment hamulcowy: ufix16_En3 (N*m x 8) ----
    // Zrodlo A (SW2 = 0): przelaczniki. SW0 = 0: brak hamowania; SW0 = 1, SW1 = 0: 4000 N*m; SW1 = 1: 8000 N*m
    wire [15:0] tb = !sw0_s[1] ? 16'h0000 : (sw1_s[1] ? 16'hFA00 : 16'h7D00);
    // Zrodlo B (SW2 = 1): ramka MOSI odebrana przez SPI (przed pierwsza poprawna ramka TB = 0)
    wire [15:0] spi_tb_f, spi_tb_r;
    wire [15:0] tbf_sel = sw2_s[1] ? spi_tb_f : tb;
    wire [15:0] tbr_sel = sw2_s[1] ? spi_tb_r : tb;

    // moment trafia do obiektu przez rejestry, ktore zmieniaja sie tylko na impulsie ce
    // (wtedy sciezki z nich maja >= 47 taktow, jak reszta obiektu; patrz nexys4ddr.xdc)
    reg [15:0] tb_ce_f = 16'h0000, tb_ce_r = 16'h0000;
    always @(posedge clk100) if (ce) begin
        tb_ce_f <= tbf_sel;
        tb_ce_r <= tbr_sel;
    end

    // ---- obiekt z HDL Codera ----
    wire               ce_out;
    wire signed [15:0] v_acc;     // v' sfix16_En11
    wire        [15:0] v_car;     // ufix16_En10
    wire        [15:0] w_f;       // ufix16_En8
    wire signed [15:0] mu_f;      // sfix16_En14
    wire        [15:0] w_r;       // ufix16_En8
    wire signed [15:0] mu_r;      // sfix16_En14

    model_fpga u_plant (
        .clk(clk100), .reset_x(rst), .clk_enable(ce),
        .tb_f(tb_ce_f), .tb_r(tb_ce_r),
        .ce_out(ce_out), .v(v_acc), .v_car(v_car),
        .w_f(w_f), .mu_f(mu_f), .w_r(w_r), .mu_r(mu_r)
    );

    // ---- slave SPI ----
    wire [15:0] rx_cnt, err_cnt;
    wire        spi_tb_valid, spi_timeout, spi_busy;
    spi_slave u_spi (
        .clk(clk100), .rst(rst),
        .sclk(spi_sclk), .cs_n(spi_cs_n), .mosi(spi_mosi), .miso(spi_miso),
        .snap_en(ce_out),
        .v_acc(v_acc), .v_car(v_car), .w_f(w_f), .mu_f(mu_f), .w_r(w_r), .mu_r(mu_r),
        .tb_f(spi_tb_f), .tb_r(spi_tb_r), .tb_valid(spi_tb_valid),
        .rx_cnt(rx_cnt), .err_cnt(err_cnt), .timeout(spi_timeout), .busy(spi_busy)
    );

    // ---- tetno: przelaczaj co 4096 probek obiektu (0,5 s) ----
    reg [12:0] hb_cnt = 13'd0;
    reg        hb     = 1'b0;
    always @(posedge clk100) begin
        if (rst) begin
            hb_cnt <= 13'd0;
            hb     <= 1'b0;
        end else if (ce_out) begin
            if (hb_cnt == 13'd4095) begin
                hb_cnt <= 13'd0;
                hb     <= ~hb;
            end else begin
                hb_cnt <= hb_cnt + 13'd1;
            end
        end
    end

    assign led[5:0]   = v_car[15:10];
    assign led[13:6]  = w_f[15:8];
    assign led[14]    = sw2_s[1] & spi_timeout;
    assign led[15]    = hb;

    // ---- wyswietlacz: strona wybierana przyciskiem BTNL ----
    wire btn_p;
    btn_pulse u_btn (.clk(clk100), .btn(btnl), .pulse(btn_p));
    reg [1:0] mode = 2'd0;                             // 0 = v, 1 = omega_f, 2 = rx_cnt, 3 = err_cnt
    always @(posedge clk100) if (btn_p) mode <= mode + 2'd1;

    // wartosci przechwytywane raz na probke obiektu (zmieniaja sie rzadko)
    reg [15:0] v_disp = 16'd0;                         // ufix16_En10 [m/s]
    reg [15:0] w_disp = 16'd0;                         // ufix16_En8 [rad/s] (= w_f)
    always @(posedge clk100) if (ce_out) begin
        v_disp <= v_car;
        w_disp <= w_f;
    end

    // wartosc x 10 (jedno miejsce po przecinku): x*10 = (x<<3) + (x<<1), potem usuniecie czesci ulamkowej
    wire [19:0] v_x10 = {v_disp, 3'b000} + {v_disp, 1'b0};   // x w formacie En10
    wire [19:0] w_x10 = {w_disp, 3'b000} + {w_disp, 1'b0};   // x w formacie En8
    wire [9:0]  v10   = v_x10[19:10];                  // 0 ... 639
    wire [11:0] w10   = w_x10[19:8];                   // 0 ... 2559
    wire [11:0] rx_s  = (rx_cnt  > 16'd4095) ? 12'd4095 : rx_cnt[11:0];
    wire [11:0] err_s = (err_cnt > 16'd4095) ? 12'd4095 : err_cnt[11:0];

    reg [11:0] val;
    always @* begin
        case (mode)
            2'd0:    val = {2'b00, v10};
            2'd1:    val = w10;
            2'd2:    val = rx_s;
            default: val = err_s;
        endcase
    end
    wire dec = (mode == 2'd0) || (mode == 2'd1);       // strony v i omega maja jedno miejsce po przecinku

    wire [15:0] bcd;                                   // 4 cyfry dziesietne
    bin2bcd12 u_bcd (.clk(clk100), .bin(val), .bcd(bcd));
    seg7_scan u_disp (.clk(clk100), .bcd(bcd), .mode(mode), .dec(dec), .seg(seg), .dp(dp), .an(an));
endmodule


// ---------------------------------------------------------------------------------
// Przycisk z odbijaniem stykow: kazde nacisniecie daje jeden impuls (jeden takt).
module btn_pulse (
    input  wire clk,
    input  wire btn,
    output reg  pulse = 1'b0
);
    reg [1:0]  sync   = 2'b00;
    reg [19:0] cnt    = 20'd0;
    reg        stable = 1'b0;
    reg        stable_d = 1'b0;
    always @(posedge clk) begin
        sync <= {sync[0], btn};
        if (sync[1] != stable) begin
            cnt <= cnt + 20'd1;
            if (cnt == 20'd1_000_000) begin            // 10 ms stabilnego stanu
                stable <= sync[1];
                cnt    <= 20'd0;
            end
        end else begin
            cnt <= 20'd0;
        end
        stable_d <= stable;
        pulse    <= stable & ~stable_d;                // zbocze narastajace = klikniecie
    end
endmodule


// ---------------------------------------------------------------------------------
// Konwersja 12-bitowej liczby na 4 cyfry BCD (algorytm "double dabble", sekwencyjnie).
module bin2bcd12 (
    input  wire        clk,
    input  wire [11:0] bin,
    output reg  [15:0] bcd = 16'd0
);
    reg [27:0] shift = 28'd0;
    reg [3:0]  cnt   = 4'd0;
    reg        busy  = 1'b0;
    reg [27:0] adj;
    always @* begin
        adj = shift;
        if (adj[15:12] >= 4'd5) adj[15:12] = adj[15:12] + 4'd3;
        if (adj[19:16] >= 4'd5) adj[19:16] = adj[19:16] + 4'd3;
        if (adj[23:20] >= 4'd5) adj[23:20] = adj[23:20] + 4'd3;
        if (adj[27:24] >= 4'd5) adj[27:24] = adj[27:24] + 4'd3;
    end
    always @(posedge clk) begin
        if (!busy) begin
            shift <= {16'd0, bin};
            cnt   <= 4'd0;
            busy  <= 1'b1;
        end else if (cnt == 4'd12) begin
            bcd  <= shift[27:12];
            busy <= 1'b0;
        end else begin
            shift <= adj << 1;
            cnt   <= cnt + 4'd1;
        end
    end
endmodule


// ---------------------------------------------------------------------------------
// Multipleksowane sterowanie 8 cyframi 7-segmentowymi (segmenty i anody aktywne niskie).
// AN3..AN0 = 4 cyfry wartosci; AN7 = litera strony: 'u' (v), 'o' (omega), 'r' (ramki OK), 'E' (bledy).
// dec = 1: wartosc ma jedno miejsce po przecinku (kropka przy AN1); dec = 0: liczba calkowita.
module seg7_scan (
    input  wire        clk,
    input  wire [15:0] bcd,
    input  wire [1:0]  mode,
    input  wire        dec,
    output reg  [6:0]  seg,
    output reg         dp,
    output reg  [7:0]  an
);
    reg [16:0] cnt = 17'd0;
    always @(posedge clk) cnt <= cnt + 17'd1;
    wire [2:0] idx = cnt[16:14];                       // ok. 1,3 ms na cyfre

    function [6:0] enc;                                 // {g,f,e,d,c,b,a}, 0 = segment swieci
        input [3:0] d;
        case (d)
            4'd0: enc = 7'b1000000;
            4'd1: enc = 7'b1111001;
            4'd2: enc = 7'b0100100;
            4'd3: enc = 7'b0110000;
            4'd4: enc = 7'b0011001;
            4'd5: enc = 7'b0010010;
            4'd6: enc = 7'b0000010;
            4'd7: enc = 7'b1111000;
            4'd8: enc = 7'b0000000;
            4'd9: enc = 7'b0010000;
            default: enc = 7'b1111111;
        endcase
    endfunction

    localparam [6:0] BLANK = 7'b111_1111;

    always @* begin
        an  = 8'b1111_1111;
        seg = BLANK;
        dp  = 1'b1;
        case (idx)
            3'd0: begin an = 8'b1111_1110; seg = enc(bcd[3:0]); end
            3'd1: begin
                an = 8'b1111_1101;
                if (dec) begin seg = enc(bcd[7:4]); dp = 1'b0; end                       // jednosci + kropka
                else     seg = (bcd[15:4] == 12'd0) ? BLANK : enc(bcd[7:4]);             // dziesiatki (liczba calkowita)
            end
            3'd2: begin an = 8'b1111_1011; seg = (bcd[15:8]  == 8'd0) ? BLANK : enc(bcd[11:8]);  end
            3'd3: begin an = 8'b1111_0111; seg = (bcd[15:12] == 4'd0) ? BLANK : enc(bcd[15:12]); end
            3'd7: begin
                an = 8'b0111_1111;
                case (mode)
                    2'd0:    seg = 7'b1100011;          // 'u'
                    2'd1:    seg = 7'b0100011;          // 'o'
                    2'd2:    seg = 7'b0101111;          // 'r'
                    default: seg = 7'b0000110;          // 'E'
                endcase
            end
            default: begin an = 8'b1111_1111; end
        endcase
    end
endmodule
