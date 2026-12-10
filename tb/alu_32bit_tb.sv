`timescale 1ns/1ps

module alu_32bit_tb;

    localparam WIDTH = 32;

    logic             clk;
    logic             rst_n;
    logic [WIDTH-1:0] a_in;
    logic [WIDTH-1:0] b_in;
    logic [3:0]       alu_ctrl;

    wire  [WIDTH-1:0] result;
    wire              zero;
    wire              carry;
    wire              overflow;
    wire              negative;

    int pass_count = 0;
    int fail_count = 0;

    // DUT Instantiation
    alu_32bit #(.WIDTH(WIDTH)) dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .a_in     (a_in),
        .b_in     (b_in),
        .alu_ctrl (alu_ctrl),
        .result   (result),
        .zero     (zero),
        .carry    (carry),
        .overflow (overflow),
        .negative (negative)
    );

    // 100 MHz Clock (10 ns period)
    initial clk = 0;
    always #5 clk = ~clk;

    // Self-Checking Task (accounts for 2-cycle pipeline latency)
    task automatic check_alu(
        input logic [WIDTH-1:0] a,
        input logic [WIDTH-1:0] b,
        input logic [3:0]       op,
        input string            label
    );
        logic [WIDTH-1:0] exp_res;
        logic             exp_zero, exp_carry, exp_ovf, exp_neg;
        logic [WIDTH:0]   tmp_add, tmp_sub;

        // Golden Reference Model
        exp_carry = 1'b0;
        exp_ovf   = 1'b0;
        tmp_add   = {1'b0, a} + {1'b0, b};
        tmp_sub   = {1'b0, a} - {1'b0, b};

        case (op)
            4'b0000: begin
                exp_res   = tmp_add[WIDTH-1:0];
                exp_carry = tmp_add[WIDTH];
                exp_ovf   = (a[WIDTH-1] == b[WIDTH-1]) && (exp_res[WIDTH-1] != a[WIDTH-1]);
            end
            4'b0001: begin
                exp_res   = tmp_sub[WIDTH-1:0];
                exp_carry = ~tmp_sub[WIDTH];
                exp_ovf   = (a[WIDTH-1] != b[WIDTH-1]) && (exp_res[WIDTH-1] != a[WIDTH-1]);
            end
            4'b0010: exp_res = a & b;
            4'b0011: exp_res = a | b;
            4'b0100: exp_res = a ^ b;
            4'b0101: exp_res = ~(a | b);
            4'b0110: exp_res = a << b[4:0];
            4'b0111: exp_res = a >> b[4:0];
            4'b1000: exp_res = $signed(a) >>> b[4:0];
            4'b1001: exp_res = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            4'b1010: exp_res = (a < b) ? 32'd1 : 32'd0;
            default: exp_res = 32'd0;
        endcase

        exp_zero = (exp_res == 32'd0);
        exp_neg  = exp_res[WIDTH-1];

        // Drive inputs before posedge
        @(negedge clk);
        a_in     = a;
        b_in     = b;
        alu_ctrl = op;

        // Wait 2 clock cycles (input reg + output reg)
        @(posedge clk);
        @(posedge clk);
        #1;

        // Compare DUT output with Golden Model
        if (result === exp_res && zero === exp_zero &&
            carry === exp_carry && overflow === exp_ovf && negative === exp_neg) begin
            pass_count++;
        end else begin
            fail_count++;
            $display("[FAIL] %s | op=%b A=%h B=%h -> Got res=%h (Z=%b C=%b V=%b N=%b), Exp res=%h (Z=%b C=%b V=%b N=%b)",
                     label, op, a, b, result, zero, carry, overflow, negative,
                     exp_res, exp_zero, exp_carry, exp_ovf, exp_neg);
        end
    endtask

    // Main Test Sequence
    initial begin
        $dumpfile("build/alu_32bit.vcd");
        $dumpvars(0, alu_32bit_tb);

        // Reset sequence
        rst_n = 0; a_in = 0; b_in = 0; alu_ctrl = 0;
        repeat (3) @(posedge clk);
        rst_n = 1;

        // 1. Directed Corner Cases
        check_alu(32'd15,        32'd10,        4'b0000, "ADD_BASIC");
        check_alu(32'h7FFF_FFFF, 32'd1,         4'b0000, "ADD_SIGNED_OVF");
        check_alu(32'hFFFF_FFFF, 32'd1,         4'b0000, "ADD_CARRY_ZERO");
        check_alu(32'd20,        32'd20,        4'b0001, "SUB_ZERO");
        check_alu(32'h8000_0000, 32'd1,         4'b0001, "SUB_SIGNED_OVF");
        check_alu(32'hAAAA_5555, 32'h0F0F_0F0F, 4'b0010, "AND_TEST");
        check_alu(32'hAAAA_5555, 32'h0F0F_0F0F, 4'b0011, "OR_TEST");
        check_alu(32'hFFFF_0000, 32'h0000_FFFF, 4'b0100, "XOR_TEST");
        check_alu(32'h0000_0000, 32'h0000_0000, 4'b0101, "NOR_TEST");
        check_alu(32'h0000_0001, 32'd4,         4'b0110, "SLL_TEST");
        check_alu(32'h8000_0000, 32'd4,         4'b0111, "SRL_TEST");
        check_alu(32'h8000_0000, 32'd4,         4'b1000, "SRA_SIGN_EXT");
        check_alu(-32'sd5,       32'sd3,        4'b1001, "SLT_SIGNED");
        check_alu(32'hFFFF_FFFB, 32'd3,         4'b1010, "SLTU_UNSIGNED");

        // 2. 100 Randomized Tests across all valid opcodes
        for (int i = 0; i < 100; i++) begin
            check_alu($urandom(), $urandom(), $urandom_range(0, 10), $sformatf("RAND_%0d", i));
        end

        $display("==========================================");
        $display("SIMULATION SUMMARY: PASS = %0d | FAIL = %0d", pass_count, fail_count);
        $display("==========================================");
        $finish;
    end

endmodule