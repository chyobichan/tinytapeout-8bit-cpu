// 8-bit accumulator CPU core for Tiny Tapeout (v0.2)
// Instruction: 13 bits = {opcode[4:0], operand[7:0]}
//   00 NOP | 01 LDI | 02 ADD | 03 SUB | 04 AND | 05 OR | 06 XOR
//   07 ADDR r | 08 MOVR r | 09 STORE r | 0A OUT | 0B IN
//   0C JMP | 0D JZ | 0E JC | 0F HALT | 10 SHR | 11 SHL
// r: 0=A itself, 1..3 = R1..R3. SUB sets C on borrow.
// SHR: C=old A[0]. SHL: C=old A[7]. Loads set Z, keep C. Logic ops clear C.
`default_nettype none
module cpu_core (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tick,
    input  wire [7:0]  in_data,
    input  wire [12:0] rom_data,
    output wire [4:0]  pc,
    output reg  [7:0]  out_data,
    output reg         halted
);
    reg [7:0] a;
    reg [7:0] r1, r2, r3;
    reg       z_flag, c_flag;
    reg [4:0] pc_r;
    assign pc = pc_r;

    wire [4:0] op  = rom_data[12:8];
    wire [7:0] imm = rom_data[7:0];

    reg [7:0] rsel;
    always @* begin
        case (imm[1:0])
            2'd0: rsel = a;
            2'd1: rsel = r1;
            2'd2: rsel = r2;
            default: rsel = r3;
        endcase
    end

    wire [8:0] add_res  = {1'b0, a} + {1'b0, imm};
    wire [8:0] addr_res = {1'b0, a} + {1'b0, rsel};
    wire [8:0] sub_res  = {1'b0, a} - {1'b0, imm};

    always @(posedge clk) begin
        if (!rst_n) begin
            a <= 8'd0; r1 <= 8'd0; r2 <= 8'd0; r3 <= 8'd0;
            z_flag <= 1'b0; c_flag <= 1'b0;
            pc_r <= 5'd0; out_data <= 8'd0; halted <= 1'b0;
        end else if (tick && !halted) begin
            pc_r <= pc_r + 5'd1;
            case (op)
                5'h00: ; // NOP
                5'h01: begin a <= imm; z_flag <= (imm == 8'd0); end
                5'h02: begin a <= add_res[7:0]; c_flag <= add_res[8]; z_flag <= (add_res[7:0] == 8'd0); end
                5'h03: begin a <= sub_res[7:0]; c_flag <= sub_res[8]; z_flag <= (sub_res[7:0] == 8'd0); end
                5'h04: begin a <= a & imm; c_flag <= 1'b0; z_flag <= ((a & imm) == 8'd0); end
                5'h05: begin a <= a | imm; c_flag <= 1'b0; z_flag <= ((a | imm) == 8'd0); end
                5'h06: begin a <= a ^ imm; c_flag <= 1'b0; z_flag <= ((a ^ imm) == 8'd0); end
                5'h07: begin a <= addr_res[7:0]; c_flag <= addr_res[8]; z_flag <= (addr_res[7:0] == 8'd0); end
                5'h08: begin a <= rsel; z_flag <= (rsel == 8'd0); end
                5'h09: begin
                    case (imm[1:0])
                        2'd1: r1 <= a;
                        2'd2: r2 <= a;
                        2'd3: r3 <= a;
                        default: ;
                    endcase
                end
                5'h0A: out_data <= a;
                5'h0B: begin a <= in_data; z_flag <= (in_data == 8'd0); end
                5'h0C: pc_r <= imm[4:0];
                5'h0D: if (z_flag) pc_r <= imm[4:0];
                5'h0E: if (c_flag) pc_r <= imm[4:0];
                5'h0F: halted <= 1'b1;
                5'h10: begin a <= {1'b0, a[7:1]}; c_flag <= a[0]; z_flag <= (a[7:1] == 7'd0); end
                5'h11: begin a <= {a[6:0], 1'b0}; c_flag <= a[7]; z_flag <= (a[6:0] == 7'd0); end
                default: ;
            endcase
        end
    end
endmodule
