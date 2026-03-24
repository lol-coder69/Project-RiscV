module ALUDecoder(
input wire [1:0] ALUOp, //from Main control unit
input wire[2:0] func3, //instruction bits
input wire func7_5, //instruction bits
output reg [6:0] ALU_control //opcode input of ALU32bit.v
);

always@(*)begin
case(ALUOp)
2'b00:ALU_control = 7'b000_0000; //Memory fetch(force add)
2'b01:ALU_control = 7'b000_1000; //Branch (force subtract to use the zero flag)

2'b10:begin //R-type operations
case(func3)
3'b000:begin
if(func7_5)
ALU_control = 7'b000_1000; //subtraction
else
ALU_control = 7'b000_0000; //Addition
end
3'b100:ALU_control = 7'b000_0100; //xor 
3'b110:ALU_control = 7'b000_0110; //or 
3'b111:ALU_control = 7'b000_0111; //and 
3'b001:ALU_control = 7'b000_0001; //logical shift left 
3'b010:ALU_control = 7'b000_0010; //Set less than
3'b011:ALU_control = 7'b000_0011; //Set less then (unsigned)

3'b101:begin
if(func7_5)
ALU_control = 7'b000_1101; //arithmetic shift right 
else
ALU_control = 7'b000_0101; //logical shift right
end
default:ALU_control = 7'b000_0000;
endcase
end
2'b11: begin // I-type operations
case(func3)
3'b000: ALU_control = 7'b000_0000; // ADDI (force add, ignore func7_5)
3'b100: ALU_control = 7'b000_0100; // XORI
3'b110: ALU_control = 7'b000_0110; // ORI
3'b111: ALU_control = 7'b000_0111; // ANDI
3'b001: ALU_control = 7'b000_0001; // SLLI
3'b010: ALU_control = 7'b000_0010; // SLTI
3'b011: ALU_control = 7'b000_0011; // SLTIU
                    
3'b101: begin
if(func7_5)
ALU_control = 7'b000_1101; // SRAI
else
ALU_control = 7'b000_0101; // SRLI
end
default: ALU_control = 7'b000_0000;
endcase
end    
               
default:ALU_control = 7'b000_0000;
endcase
end

endmodule
