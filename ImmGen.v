module ImmGenerator(
input wire clock,
input  wire[31:0] instruct,
output  reg[31:0] Imm_Out
);
always @(*)  begin
case(instruct[6:0])
7'b0010011: begin //Type-I Instructions
case(instruct[14:12])
3'b001,3'b101: Imm_Out = {27'b0, instruct[24:20]};
default: Imm_Out = {{20{instruct[31]}}, instruct[31:20]};
endcase
end
7'b0000011,7'b1100111:begin //Load Instruction
Imm_Out = {{20{instruct[31]}},instruct[31:20]};
end
7'b0100011:begin //Type-S Instruction
Imm_Out = {{20{instruct[31]}},instruct[31:25],instruct[11:7]};
end
7'b1100011:begin //Type-B Instruction
Imm_Out = {{20{instruct[31]}},instruct[7],instruct[30:25],instruct[11:8],1'b0};
end
7'b0110111,7'b0010111:begin //Type-U Instruction
Imm_Out = {instruct[31:12],12'b0};
end
7'b1101111:begin //Type-J Instruction
Imm_Out = {{12{instruct[31]}},instruct[19:12],instruct[20],instruct[30:21],1'b0};
end
default:begin
Imm_Out = 32'b0;
end
endcase
end
endmodule
