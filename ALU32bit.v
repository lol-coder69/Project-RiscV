module alu32bit(
input [31:0] a,
input [31:0] b,
input [6:0] opcode, //7 bit opcode
output reg [31:0]res,
output reg [31:0]res_High,
output reg zf, //zero flag
output reg sf, //sign flag
output reg cf, //carry flag
output reg lt, //less than
output reg gt, //greater than
output reg ult, //less than (for unsigned integers)
output reg ugt, //greater than (for unsigned integers)
output reg eq //equal to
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

wire [63:0] Prod;
wire [63:0] SnProd;
wire [63:0] USnProd;

assign Prod = (a*b);
assign SnProd = ($signed(a)*$signed(b));
assign USnProd = ($signed(a)*$signed({1'b0,b}));

always@(*)begin
cf = 1'b0;
res_High = 32'd0;

//Comparison Flags
eq = (a==b);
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

//RV32I Multiplication Operations
imul:res = Prod[31:0];
imul_h:res = SnProd[63:32];
imul_hsU:res = USnProd[63:32];
imul_hU:res = Prod[63:32];

default:res = 32'd0;//Default case to prevent latches
endcase

zf = (res == 32'd0)?1'b1:1'b0;
sf = res;

end
endmodule
