module ControlUnit(
input wire clk,
input wire rst,
input wire [6:0] opcode,
// Datapath Control signals
output reg PCWrite, // Enables writing to the Program Counter
output reg PCWrite_Cond,
output reg AddrSlc, // Selects Memory Address: 0=PC (Fetch), 1=Result (Mem)
output reg MemWrite, // Enables Memory Write
output reg IRWrite, // Enables writing to the Instruction Register
output reg [1:0] Res, // Selects what goes back to RegFile (00=ALU, 01=DataMem, 10=ALUOut)
output reg ALU_SlcA, // ALU Operand A: 0=PC, 1=Register A
output reg [1:0] ALU_SlcB, // ALU Operand B: 00=Reg B, 01=Imm, 10=4 (for PC+4)
output reg [1:0] ImmSrc, // ALU Operand B: 00=Reg B, 01=Imm, 10=4 (for PC+4)
output reg RegWrite, // Enables writing to the Register File
output reg [1:0] ALUOp  // Enables writing to the Register File
);
// State Encodings
localparam FETCH = 4'd0;
localparam DECODE = 4'd1;
localparam MEMADR = 4'd2;
localparam MEMREAD = 4'd3;
localparam MEMWB = 4'd4;
localparam MEMWRITE = 4'd5;
localparam EXECR = 4'd6;
localparam EXECI = 4'd7;
localparam ALUWB = 4'd8;
localparam BRANCH = 4'd9;
localparam JAL = 4'd10;

//RISC-V base opcodes
 localparam OP_LOAD  = 7'b0000011;
 localparam OP_STORE = 7'b0100011;
 localparam OP_RTYPE = 7'b0110011;
 localparam OP_ITYPE = 7'b0010011;
 localparam OP_BRANCH = 7'b1100011;
 localparam OP_JAL = 7'b1101111;

reg [3:0] state, next_state;

//state register(Sequential)
always@(posedge clk)begin
if(rst)
state <= FETCH;
else
state <= next_state;
end

//next state logic(combinational)
always@(*)begin
case(state)
FETCH:next_state = DECODE;
DECODE:begin
case(opcode)
OP_LOAD, OP_STORE:next_state = MEMADR;
OP_RTYPE:next_state = EXECR;
OP_ITYPE:next_state = EXECI;
OP_BRANCH:next_state = BRANCH;
OP_JAL:next_state = JAL;
default:next_state = FETCH; //fallback
endcase
end
MEMADR:begin
if(opcode == OP_LOAD)
next_state = MEMREAD;
else if(opcode == OP_STORE)
next_state = MEMWRITE;
else
next_state = FETCH;
end
MEMREAD:next_state = MEMWB;
MEMWB:next_state = FETCH;
MEMWRITE:next_state = FETCH;
EXECR:next_state = ALUWB;
EXECI:next_state = ALUWB;
ALUWB:next_state = FETCH;
BRANCH:next_state = FETCH;
JAL:next_state = ALUWB;
default:next_state = FETCH;
endcase
end

//output Logic(combinational)
always@(*)begin
//default to prevent unintended Latches
PCWrite   = 1'b0; 
PCWrite_Cond = 1'b0;
AddrSlc    = 1'b0;
MemWrite  = 1'b0;
IRWrite   = 1'b0;
Res = 2'b00;
ALU_SlcA   = 1'b0;
ALU_SlcB   = 2'b00;
ImmSrc    = 2'b00;
RegWrite  = 1'b0;
ALUOp     = 2'b00;
//Decode immediate type based on opcode early
case(opcode)
OP_STORE:ImmSrc = 2'b01; //S-type
OP_BRANCH:ImmSrc = 2'b10; //B-type
OP_JAL:ImmSrc = 2'b11; //J-type
default:ImmSrc = 2'b00; //I-type Default
endcase

case(state)
FETCH:begin
AddrSlc  = 1'b0; //Read from PC
IRWrite = 1'b1; //Save instruction to IR
ALU_SlcA = 1'b0; //PC
ALU_SlcB = 2'b10; //Constant 4
ALUOp = 2'b00; //Add (PC + 4)
Res = 2'b10; //Route ALU Result
PCWrite = 1'b1; //Update PC
end
DECODE:begin
ALU_SlcA = 1'b0; //PC
ALU_SlcB = 2'b01; //Immediate
ALUOp = 2'b00; //Add(Calculate Branch Target just in case)
end
MEMADR:begin
ALU_SlcA = 1'b0; //Register Rs1
ALU_SlcB = 2'b01; //Immediate offest
ALUOp = 2'b00; //Add
end
MEMREAD:begin
Res = 2'b00;
AddrSlc = 1'b1; //Read from ALUOut
end
MEMWB:begin
Res = 2'b01; //Data from memory
RegWrite = 1'b1;
end
MEMWRITE:begin
AddrSlc = 1'b1; //Address from ALUOut
MemWrite = 1'b1; //Enable memory write
end
EXECR:begin
ALU_SlcA = 1'b1; //Register rs1
ALU_SlcB = 2'b00; //Register rs2
ALUOp = 2'b10; //R-type operation(Tells ALU Decoder to look at func3
end
EXECI:begin
ALU_SlcA = 1'b1;   // Register rs1
ALU_SlcB = 2'b01;  // Immediate
ALUOp = 2'b11;  // I-Type operation
end
ALUWB: begin
Res = 2'b00; // ALU Output
RegWrite = 1'b1;
end
BRANCH:begin
ALU_SlcA = 1'b1;   // Register rs1
ALU_SlcB = 2'b00;  // Register rs2
ALUOp = 2'b01;  // Subtract (for comparison)
Res = 2'b00;
PCWrite_Cond = 1'b1;
end
JAL:begin
ALU_SlcA = 1'b0; //PC
ALU_SlcB = 2'b11; //Immediate(Wait, ensure ImmSrc is 2'b11 for J-type)
ALUOp = 2'b00; // Add (PC + Immediate) for jump target
PCWrite = 1'b1; // Unconditional jump
Res = 2'b10; // Route PC+4 back to RegFile
RegWrite = 1'b1; //saves the register write address
end
endcase
    end

endmodule
