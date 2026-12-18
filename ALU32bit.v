module alu32bit(
input [31:0] a,
input [31:0] b,
input [6:0] opcode, //7 bit opcode
output reg [31:0]res,
output reg zf, //zero flag
output reg sf, //sign flag
output reg cf, //carry flag
output reg lt, //less than
output reg gt, //greater than
output reg ult, //less than (for unsigned integers)
output reg ugt //greater than (for unsigned integers)
);

localparam Add = 7'b000_0000;
localparam Sub = 7'b000_1000;
localparam Lsl = 7'b000_0001; //Logical Shift Left
localparam Slt = 7'b000_0010; //Set less than
localparam SltU = 7'b000_0011; //Set less than(unsigned)
localparam Xor = 7'b000_0100;
localparam Lsr = 7'b000_0101; //Logical Shift Right
localparam Asr = 7'b000_1101; //Arithmetic shift right
localparam Asl = 7'b000_1111; //Arithmetic shift Left
localparam Or = 7'b000_0110;
localparam And = 7'b000_0111;

always@(*)begin
cf = 1'b0;

//Comparison Flags
lt  = ($signed(a) < $signed(b)); 
gt  = ($signed(a) > $signed(b));
ult = (a < b); 
ugt = (a > b);

case(opcode)
//RV32I Arithmetic  and Logical operations
Add:res = a + b;
Sub:begin
res = a - b;
if(a < b)
cf = 1'b1;
end
And:res = a & b;
Or:res = a | b;
Xor:res = a ^ b;

//RV32I Shift Operations
Lsl:res = a << b[4:0];
Lsr:res = a >> b[4:0];
Asr:res = $signed(a) >>> b[4:0];
Asl:res = $signed(a) <<< b[4:0];

//RV32I set less than (slt) operation
Slt:res = {31'd0,lt};
SltU:res = {31'd0,ult};

default:res = 32'd0;//Default case to prevent latches
endcase

zf = (res == 32'd0)?1'b1:1'b0;
sf = res[31];

end
endmodule

//separate module for 32-bit multiplication and division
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
wire signed [32:0] op1_ext = {op1signed & op1[31], op1};
wire signed [32:0] op2_ext = {op2signed & op2[31], op2};
wire signed [65:0] product = (op1_ext * op2_ext);

// RISC-V signed division overflow case
wire division_ovf = (op1 == 32'h8000_0000) && (op2 == 32'hFFFF_FFFF);

always @(*) begin
case(rv32m_in)
MUL:res = product[31:0];
MULH:res = product[63:32];
MULH_SU:res = product[63:32];
MULH_U:res = product[63:32];
//Division and remainder
DIV:begin
if(op2 == 32'd0)
res = 32'hFFFF_FFFF;
else if(division_ovf)
res = 32'h8000_0000;
else
res = $signed(op1)/$signed(op2);
end
DIV_U: res = (op2 == 32'd0) ? 32'hFFFF_FFFF : (op1/op2);
REM:begin
if(op2 == 32'd0)
res = op1;
else if(division_ovf)
res = 32'd0;
else
res = $signed(op1)%$signed(op2);
end
REM_U:res = (op2 == 32'd0) ? op1: (op1%op2);
default: res = 32'd0;
endcase
end 
endmodule
