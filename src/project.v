// Tiny Tapeout top: 8-bit CPU with 4 selectable ROM programs (v0.2)
// ui_in[1:0] speed (0=every clk, 1=/256, 2=/65536, 3=/2^24)
// ui_in[2] single-step mode, ui_in[3] step button (rising edge)
// ui_in[5:4] program select (latched while rst_n is low)
// ui_in[7:4] 4-bit data input for the IN instruction
// uo_out = OUT register, uio_out = {halted, prog[1:0], pc[4:0]} (debug)
`default_nettype none
module tt_um_chyobichan_cpu (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    reg [23:0] div;
    reg        step_d;
    reg [1:0]  prog;
    always @(posedge clk) begin
        if (!rst_n) begin
            div <= 24'd0;
            step_d <= 1'b0;
            prog <= ui_in[5:4];
        end else begin
            div <= div + 24'd1;
            step_d <= ui_in[3];
        end
    end

    reg tick_auto;
    always @* begin
        case (ui_in[1:0])
            2'd0: tick_auto = 1'b1;
            2'd1: tick_auto = (div[7:0] == 8'd0);
            2'd2: tick_auto = (div[15:0] == 16'd0);
            default: tick_auto = (div == 24'd0);
        endcase
    end
    wire step_edge = ui_in[3] & ~step_d;
    wire tick = ui_in[2] ? step_edge : tick_auto;

    wire [4:0] pc;
    wire [12:0] rom_data;
    wire [7:0] out_data;
    wire halted;

    cpu_core core (
        .clk(clk), .rst_n(rst_n), .tick(tick),
        .in_data({4'b0000, ui_in[7:4]}), .rom_data(rom_data),
        .pc(pc), .out_data(out_data), .halted(halted)
    );
    prog_rom rom (.prog(prog), .pc(pc), .data(rom_data));

    assign uo_out  = out_data;
    assign uio_out = {halted, prog, pc};
    assign uio_oe  = 8'hFF;

    wire _unused = &{ena, uio_in, 1'b0};
endmodule

// 4 programs x 32 instructions.
// P0 Fibonacci | P1 Collatz | P2 Square | P3 LFSR (Galois, mask 0xB8)
module prog_rom (
    input  wire [1:0]  prog,
    input  wire [4:0]  pc,
    output reg  [12:0] data
);
    always @* begin
        case ({prog, pc})
            // ---- P0 Fibonacci ----
            {2'd0, 5'd0}:  data = {5'h01, 8'd0};   // LDI 0
            {2'd0, 5'd1}:  data = {5'h09, 8'd1};   // STORE R1 (a=0)
            {2'd0, 5'd2}:  data = {5'h01, 8'd1};   // LDI 1
            {2'd0, 5'd3}:  data = {5'h09, 8'd2};   // STORE R2 (b=1)
            {2'd0, 5'd4}:  data = {5'h08, 8'd1};   // loop: MOVR R1
            {2'd0, 5'd5}:  data = {5'h0A, 8'd0};   // OUT
            {2'd0, 5'd6}:  data = {5'h07, 8'd2};   // ADDR R2
            {2'd0, 5'd7}:  data = {5'h09, 8'd3};   // STORE R3 (tmp)
            {2'd0, 5'd8}:  data = {5'h08, 8'd2};   // MOVR R2
            {2'd0, 5'd9}:  data = {5'h09, 8'd1};   // STORE R1 (a=b)
            {2'd0, 5'd10}: data = {5'h08, 8'd3};   // MOVR R3
            {2'd0, 5'd11}: data = {5'h09, 8'd2};   // STORE R2 (b=tmp)
            {2'd0, 5'd12}: data = {5'h0C, 8'd4};   // JMP loop
            // ---- P1 Collatz ----
            {2'd1, 5'd0}:  data = {5'h0B, 8'd0};   // IN
            {2'd1, 5'd1}:  data = {5'h0D, 8'd4};   // JZ load15
            {2'd1, 5'd2}:  data = {5'h09, 8'd1};   // STORE R1 (n=x)
            {2'd1, 5'd3}:  data = {5'h0C, 8'd6};   // JMP loop
            {2'd1, 5'd4}:  data = {5'h01, 8'd15};  // load15: LDI 15
            {2'd1, 5'd5}:  data = {5'h09, 8'd1};   // STORE R1
            {2'd1, 5'd6}:  data = {5'h08, 8'd1};   // loop: MOVR R1
            {2'd1, 5'd7}:  data = {5'h0A, 8'd0};   // OUT
            {2'd1, 5'd8}:  data = {5'h03, 8'd1};   // SUB 1
            {2'd1, 5'd9}:  data = {5'h0D, 8'd23};  // JZ done
            {2'd1, 5'd10}: data = {5'h08, 8'd1};   // MOVR R1
            {2'd1, 5'd11}: data = {5'h04, 8'd1};   // AND 1
            {2'd1, 5'd12}: data = {5'h0D, 8'd19};  // JZ even
            {2'd1, 5'd13}: data = {5'h08, 8'd1};   // odd: MOVR R1
            {2'd1, 5'd14}: data = {5'h11, 8'd0};   // SHL (2n)
            {2'd1, 5'd15}: data = {5'h07, 8'd1};   // ADDR R1 (3n)
            {2'd1, 5'd16}: data = {5'h02, 8'd1};   // ADD 1
            {2'd1, 5'd17}: data = {5'h09, 8'd1};   // STORE R1
            {2'd1, 5'd18}: data = {5'h0C, 8'd6};   // JMP loop
            {2'd1, 5'd19}: data = {5'h08, 8'd1};   // even: MOVR R1
            {2'd1, 5'd20}: data = {5'h10, 8'd0};   // SHR (n/2)
            {2'd1, 5'd21}: data = {5'h09, 8'd1};   // STORE R1
            {2'd1, 5'd22}: data = {5'h0C, 8'd6};   // JMP loop
            {2'd1, 5'd23}: data = {5'h0F, 8'd0};   // done: HALT
            // ---- P2 Square ----
            {2'd2, 5'd0}:  data = {5'h0B, 8'd0};   // IN
            {2'd2, 5'd1}:  data = {5'h09, 8'd1};   // STORE R1 (x)
            {2'd2, 5'd2}:  data = {5'h09, 8'd2};   // STORE R2 (count=x)
            {2'd2, 5'd3}:  data = {5'h01, 8'd0};   // LDI 0
            {2'd2, 5'd4}:  data = {5'h09, 8'd3};   // STORE R3 (acc=0)
            {2'd2, 5'd5}:  data = {5'h08, 8'd2};   // loop: MOVR R2
            {2'd2, 5'd6}:  data = {5'h0D, 8'd14};  // JZ done
            {2'd2, 5'd7}:  data = {5'h08, 8'd3};   // MOVR R3
            {2'd2, 5'd8}:  data = {5'h07, 8'd1};   // ADDR R1 (acc+=x)
            {2'd2, 5'd9}:  data = {5'h09, 8'd3};   // STORE R3
            {2'd2, 5'd10}: data = {5'h08, 8'd2};   // MOVR R2
            {2'd2, 5'd11}: data = {5'h03, 8'd1};   // SUB 1
            {2'd2, 5'd12}: data = {5'h09, 8'd2};   // STORE R2
            {2'd2, 5'd13}: data = {5'h0C, 8'd5};   // JMP loop
            {2'd2, 5'd14}: data = {5'h08, 8'd3};   // done: MOVR R3
            {2'd2, 5'd15}: data = {5'h0A, 8'd0};   // OUT
            {2'd2, 5'd16}: data = {5'h0F, 8'd0};   // HALT
            // ---- P3 LFSR ----
            {2'd3, 5'd0}:  data = {5'h0B, 8'd0};   // IN
            {2'd3, 5'd1}:  data = {5'h0D, 8'd4};   // JZ seed
            {2'd3, 5'd2}:  data = {5'h09, 8'd1};   // STORE R1 (state=x)
            {2'd3, 5'd3}:  data = {5'h0C, 8'd6};   // JMP loop
            {2'd3, 5'd4}:  data = {5'h01, 8'hA5};  // seed: LDI 0xA5
            {2'd3, 5'd5}:  data = {5'h09, 8'd1};   // STORE R1
            {2'd3, 5'd6}:  data = {5'h08, 8'd1};   // loop: MOVR R1
            {2'd3, 5'd7}:  data = {5'h0A, 8'd0};   // OUT
            {2'd3, 5'd8}:  data = {5'h04, 8'd1};   // AND 1 (lsb)
            {2'd3, 5'd9}:  data = {5'h0D, 8'd15};  // JZ even
            {2'd3, 5'd10}: data = {5'h08, 8'd1};   // MOVR R1
            {2'd3, 5'd11}: data = {5'h10, 8'd0};   // SHR
            {2'd3, 5'd12}: data = {5'h06, 8'hB8};  // XOR 0xB8
            {2'd3, 5'd13}: data = {5'h09, 8'd1};   // STORE R1
            {2'd3, 5'd14}: data = {5'h0C, 8'd6};   // JMP loop
            {2'd3, 5'd15}: data = {5'h08, 8'd1};   // even: MOVR R1
            {2'd3, 5'd16}: data = {5'h10, 8'd0};   // SHR
            {2'd3, 5'd17}: data = {5'h09, 8'd1};   // STORE R1
            {2'd3, 5'd18}: data = {5'h0C, 8'd6};   // JMP loop
            default: data = {5'h0F, 8'd0};         // HALT
        endcase
    end
endmodule
