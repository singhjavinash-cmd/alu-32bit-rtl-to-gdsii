module alu_32bit #(
    parameter WIDTH = 32
)(
    input  wire             clk,
    input  wire             rst_n,      // Active-low synchronous reset
    input  wire [WIDTH-1:0] a_in,
    input  wire [WIDTH-1:0] b_in,
    input  wire [3:0]       alu_ctrl,
    output reg  [WIDTH-1:0] result,
    output reg              zero,
    output reg              carry,
    output reg              overflow,
    output reg              negative
);

    // Input pipeline registers
    reg [WIDTH-1:0] a_reg, b_reg;
    reg [3:0]       ctrl_reg;

    // Internal combinational signals
    reg [WIDTH-1:0] alu_comb;
    reg             carry_comb;
    reg             ovf_comb;
    wire [WIDTH:0]  add_ext;
    wire [WIDTH:0]  sub_ext;

    assign add_ext = {1'b0, a_reg} + {1'b0, b_reg};
    assign sub_ext = {1'b0, a_reg} - {1'b0, b_reg};

    // Register inputs
    always @(posedge clk) begin
        if (!rst_n) begin
            a_reg    <= {WIDTH{1'b0}};
            b_reg    <= {WIDTH{1'b0}};
            ctrl_reg <= 4'b0000;
        end else begin
            a_reg    <= a_in;
            b_reg    <= b_in;
            ctrl_reg <= alu_ctrl;
        end
    end

    // Combinational ALU core
    always @(*) begin
        alu_comb   = {WIDTH{1'b0}};
        carry_comb = 1'b0;
        ovf_comb   = 1'b0;

        case (ctrl_reg)
            4'b0000: begin // ADD
                alu_comb   = add_ext[WIDTH-1:0];
                carry_comb = add_ext[WIDTH];
                ovf_comb   = (a_reg[WIDTH-1] == b_reg[WIDTH-1]) &&
                             (alu_comb[WIDTH-1] != a_reg[WIDTH-1]);
            end
            4'b0001: begin // SUB
                alu_comb   = sub_ext[WIDTH-1:0];
                carry_comb = ~sub_ext[WIDTH]; // 1 means no borrow
                ovf_comb   = (a_reg[WIDTH-1] != b_reg[WIDTH-1]) &&
                             (alu_comb[WIDTH-1] != a_reg[WIDTH-1]);
            end
            4'b0010: alu_comb = a_reg & b_reg;                              // AND
            4'b0011: alu_comb = a_reg | b_reg;                              // OR
            4'b0100: alu_comb = a_reg ^ b_reg;                              // XOR
            4'b0101: alu_comb = ~(a_reg | b_reg);                           // NOR
            4'b0110: alu_comb = a_reg << b_reg[4:0];                        // SLL
            4'b0111: alu_comb = a_reg >> b_reg[4:0];                        // SRL
            4'b1000: alu_comb = $signed(a_reg) >>> b_reg[4:0];              // SRA
            4'b1001: alu_comb = ($signed(a_reg) < $signed(b_reg)) ? 32'd1 : 32'd0; // SLT
            4'b1010: alu_comb = (a_reg < b_reg) ? 32'd1 : 32'd0;            // SLTU
            default: alu_comb = {WIDTH{1'b0}};
        endcase
    end

    // Balanced 3-level reduction tree for zero flag + parallel SUB equality check
    wire [7:0] zero_nibble;
    wire [1:0] zero_half;
    wire       zero_comb;

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : gen_zero_tree
            assign zero_nibble[i] = |alu_comb[i*4 +: 4];
        end
    endgenerate

    assign zero_half[0] = |zero_nibble[3:0];
    assign zero_half[1] = |zero_nibble[7:4];
    assign zero_comb    = (ctrl_reg == 4'b0001) ? (a_reg == b_reg) : ~(|zero_half);

    // Register outputs and flags
    always @(posedge clk) begin
        if (!rst_n) begin
            result   <= {WIDTH{1'b0}};
            zero     <= 1'b0;
            carry    <= 1'b0;
            overflow <= 1'b0;
            negative <= 1'b0;
        end else begin
            result   <= alu_comb;
            zero     <= zero_comb;
            carry    <= carry_comb;
            overflow <= ovf_comb;
            negative <= alu_comb[WIDTH-1];
        end
    end

endmodule
