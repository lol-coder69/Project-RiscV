module ALUDecoder(
input wire [1:0] ALUOp, //from Main control unit
input wire[2:0] func3, //instruction bits
input wire func7_5, //instruction bits
output reg [6:0] ALU_control //opcode inout of ALU32bit.v
);

always@(*)begin
case(ALUOp)
2'b00:ALU_control = 7'b00_00011; //Memory fetch(force add)
2'b01:ALU_control = 7'b00_00111; //Branch (force subtract to use the zero flag)

2'b10:begin //R-type or I-type
case(func3)
3'b000:begin
if(func7_5)
ALU_control = 7'b00_00111; //subtraction
else
ALU_control = 7'b00_00011; //Addition
end
3'b100:ALU_control = 7'b11_11111; //xor 
3'b110:ALU_control = 7'b11_11100; //or 
3'b111:ALU_control = 7'b11_11000; //and 
3'b001:ALU_control = 7'b10_00000; //logical shift left 

3'b101:begin
if(func7_5)
ALU_control = 7'b01_00000; //arithmetic shift right 
else
ALU_control = 7'b10_00001; //logical shift right
end
default:ALU_control = 7'b00_00000;
endcase
end

default:ALU_control = 7'b00_00000;
endcase
end

endmodule
