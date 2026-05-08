module RV32M(
input [2:0] rv32m_in,
input [31:0] op1,
input [31:0] op2,
output reg [31:0] res
);
localparam MUL = 3'b000;
localparam MULH = 3'b001;
localparam MULH_SU = 3'b010;
localparam MULH_U = 3'b011;
localparam DIV = 3'b100;
localparam DIV_U = 3'b101;
localparam REM = 3'b110;
localparam REM_U = 3'b111;

wire op1signed = (rv32m_in == MULH) || (rv32m_in == MULH_SU);
wire op2signed = (rv32m_in == MULH);
wire signed [32:0] op1_ext = {op1signed & op1, op1};
wire signed [32:0] op2_ext = {op2signed & op2, op2};
wire signed [65:0] product = (op1_ext * op2_ext);

always @(*) begin
case(rv32m_in)
MUL:res = product[31:0];
MULH:res = product[63:32];
MULH_SU:res = product[63:32];
MULH_U:res = product[63:32];
//Division and remainder
DIV:res = (op2==0)?32'hFFFFFFFF:($signed(op1)/$signed(op1));
DIV_U:res = (op2==0)?32'hFFFFFFFF:(op1/op2);
REM:res = (op2==0)?op1:($signed(op1)%$signed(op2));
REM_U:res = (op2==0)?op1:(op1%op2);
//default case
default:res = 32'd0;
endcase

end
endmodule
