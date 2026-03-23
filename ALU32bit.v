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

wire [63:0] Product;
wire [63:0] Sn_Product;
assign Product = (a*b);
assign Sn_Product = ($signed(a)*$signed(b));

always @(*)begin
cf = 1'b0;
res_High = 32'd0;
eq = (a == b);
lt = ($signed(a) < $signed(b)); 
gt = ($signed(a) > $signed(b));
ult = (a < b);
ugt = (a > b);

case(opcode)
//arithmetic operations
7'b00_00000:begin
res = Product[31:0];
res_High = Product[63:32];
end
7'b00_00001:begin
res = Sn_Product[31:0];
res_High = Sn_Product[63:32];
end
7'b00_00011:res = {a+b};
7'b00_00111:begin
res = {a-b};
if(a < b)begin
cf = 1'b1;
end
end
7'b00_01111:res = {a+1'b1};
7'b00_11111:res = {a-1'b1};
7'b11_00000:res = {b-1'b1};
7'b11_10000:res = {b+1'b1};

//logical operations
7'b11_11000:res = {a&b};
7'b11_11100:res = {a|b};
7'b11_11110:res = {~(a&b)};
7'b11_11111:res = {a^b};

//shift operations
7'b10_00000:res = {a<<b[4:0]};
7'b10_00001:res = {a>>b[4:0]};
7'b10_00011:res = {b<<a[4:0]};
7'b10_00111:res = {b>>a[4:0]};

//arithmetic shift operations
7'b01_00000:res = {$signed(a)>>>b[4:0]};
7'b01_00001:res = {$signed(a)<<<b[4:0]};
7'b01_00011:res = {$signed(b)>>>a[4:0]};
7'b01_00111:res = {$signed(b)<<<a[4:0]};

//rotational operations
7'b11_01000:res = {(a>>b[4:0])|(a<<(32 - b[4:0]))};
7'b11_01100:res = {(a<<b[4:0])|(a>>(32 - b[4:0]))};
7'b11_01110:res = {(b>>a[4:0])|(b<<(32 - a[4:0]))};
7'b11_01111:res = {(b<<a[4:0])|(b>>(32 - a[4:0]))};

//default case
default:res = 32'd0;

endcase
zf = (res == 32'd0)?1'b1:1'b0;
sf = res[31];
end 
endmodule
