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

localparam imul = 7'b001_0000;
localparam imul_h = 7'b001_0001;
localparam imul_hsU = 7'b001_0010;
localparam imul_hU = 7'b001_0011;

// Determine if operands should be sign-extended based on opcode
wire a_signed = (opcode == imul_h) || (opcode == imul_hsU);
wire b_signed = (opcode == imul_h);

// Create 33-bit operands. 
  // If signed, replicate the sign bit (a[31]/b[31])
  //If unsigned, pad with 0.
wire signed [32:0] imul_a = {a_signed&a[31], a};
wire signed [32:0] imul_b = {b_signed&b[31], b};

// Perform a SINGLE 66-bit signed multiplication
wire signed [65:0] Prod = (imul_a*imul_b);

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

//RV32M Multiplication Operations
imul:res = Prod[31:0]; // Lower 32 bits are the same for signed/unsigned
imul_h:res = Prod[63:32]; // High 32 bits (Signed x Signed)
imul_hsU:res = Prod[63:32]; // High 32 bits (Signed x Unsigned)
imul_hU:res = Prod[63:32]; // High 32 bits (Unsigned x Unsigned)

default:res = 32'd0;//Default case to prevent latches
endcase

zf = (res == 32'd0)?1'b1:1'b0;
sf = res[31];

end
endmodule
