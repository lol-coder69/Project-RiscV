
module ControlUnit(
    input  wire       clk,
    input  wire       rst,
    input  wire [6:0] opcode,

    // Datapath Control Signals
    output reg  PCWrite, // Unconditional PC update (FETCH, JAL)
    output reg  PCWrite_Cond,// Conditional PC update (BRANCH)
    output reg  AddrSlc, // Memory Address MUX: 0 = PC, 1 = Result (ALUOut)
    output reg  MemWrite, // Enables writing to Data Memory
    output reg   IRWrite, // Enables latching IR and OldPC
    output reg  [1:0] Res, // Result MUX: 00 = ALUOut, 01 = MDR, 10 = ALUResult
    output reg  [1:0] ALU_SlcA,// ALU SrcA MUX: 00 = PC, 01 = OldPC, 10 = Reg A (rs1)
    output reg  [1:0] ALU_SlcB,// ALU SrcB MUX: 00 = Reg B (rs2), 01 = Imm_Out, 10 = 32'd4
    output reg  RegWrite,// Enables writing Result into RegFile[rd]
    output reg  [1:0] ALUOp// To ALU Decoder: 00 = ADD, 01 = SUB, 10 = R-type, 11 = I-type
);
    // State Encodings
    localparam FETCH = 4'd0;
    localparam DECODE = 4'd1;
    localparam MEMADR = 4'd2;
    localparam MEMREAD = 4'd3;
    localparam MEMWB  = 4'd4;
    localparam MEMWRITE = 4'd5;
    localparam EXECR = 4'd6;
    localparam EXECI = 4'd7;
    localparam ALUWB = 4'd8;
    localparam BRANCH = 4'd9;
    localparam JAL  = 4'd10;
    //Additional state encodings
    localparam EXECLUI = 4'd11;
    localparam JALR_ADR = 4'd12;

    // RISC-V Base Opcodes
    localparam OP_LOAD = 7'b0000011;
    localparam OP_STORE = 7'b0100011;
    localparam OP_RTYPE = 7'b0110011;
    localparam OP_ITYPE = 7'b0010011;
    localparam OP_BRANCH = 7'b1100011;
    localparam OP_JAL = 7'b1101111;
    localparam OP_LUI = 7'b0110111;
    localparam OP_AUIPC = 7'b0010111;
    localparam OP_JALR = 7'b1100111;
    reg [3:0] state, next_state;
    // State Register (Sequential)
    always @(posedge clk) begin
        if (rst)
            state <= FETCH;
        else
            state <= next_state;
    end
    //Next-State Logic (Combinational)
    always @(*) begin
        case (state)
            FETCH:    next_state = DECODE;
            DECODE: begin
                case (opcode)
                    OP_LOAD, OP_STORE: next_state = MEMADR;
                    OP_RTYPE:next_state = EXECR;
                    OP_ITYPE:next_state = EXECI;
                    OP_BRANCH:next_state = BRANCH;
                    OP_JAL:next_state = JAL;
                    OP_LUI: next_state = EXECLUI;
                    OP_AUIPC: next_state = ALUWB;// OldPC + Imm already in ALUOut
                    OP_JALR: next_state = JALR_ADR;
                    default:next_state = FETCH;
                endcase
            end
            MEMADR: begin
                if (opcode == OP_LOAD)
                    next_state = MEMREAD;
                else if (opcode == OP_STORE)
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
            EXECLUI:next_state = ALUWB;
            JALR_ADR:next_state = JAL;
            default:next_state = FETCH;
        endcase
    end
    //Output Logic (Combinational)
    always @(*) begin
        // Default assignments prevent unintended latch inference
        PCWrite = 1'b0;
        PCWrite_Cond = 1'b0;
        AddrSlc = 1'b0;
        MemWrite  = 1'b0;
        IRWrite  = 1'b0;
        Res  = 2'b00;
        ALU_SlcA = 2'b00;
        ALU_SlcB = 2'b00;
        RegWrite = 1'b0;
        ALUOp = 2'b00;
        case (state)
            FETCH: begin
                AddrSlc  = 1'b0;  // Read instruction from PC
                IRWrite  = 1'b1;  // Latch IR <= Mem[PC] and OldPC <= PC
                ALU_SlcA = 2'b00; // PC
                ALU_SlcB = 2'b10; // Constant 4
                ALUOp = 2'b00; // ADD: PC + 4
                Res  = 2'b10; // Route combinational ALUResult to PC
                PCWrite  = 1'b1;  // Update PC <= PC + 4
            end
            DECODE: begin
                ALU_SlcA = 2'b01; // OldPC (address of current instruction)
                ALU_SlcB = 2'b01; // Sign-extended Immediate
                ALUOp = 2'b00; // ADD: precompute OldPC + Imm into ALUOut (for BRANCH/JAL)
            end
            MEMADR: begin
                ALU_SlcA = 2'b10; // Register A (rs1)
                ALU_SlcB = 2'b01; // Immediate offset
                ALUOp = 2'b00; // ADD: rs1 + Imm into ALUOut
            end
            MEMREAD: begin
                Res = 2'b00; // Route ALUOut as data address
                AddrSlc  = 1'b1;  // Select Result for memory address (MDR latches ReadData)
            end
            MEMWB: begin
                Res = 2'b01; // Route MDR (loaded data) to RegFile
                RegWrite = 1'b1;  // Write MDR to rd
            end
            MEMWRITE: begin
                Res = 2'b00; // Route ALUOut as data address
                AddrSlc  = 1'b1;  // Select Result for memory address
                MemWrite = 1'b1;  // Write Reg B (rs2) into Mem[ALUOut]
            end
            EXECR: begin
                ALU_SlcA = 2'b10; // Register A (rs1)
                ALU_SlcB = 2'b00; // Register B (rs2)
                ALUOp  = 2'b10; // R-type decode (funct3/funct7)
            end
            EXECI: begin
                ALU_SlcA = 2'b10; // Register A (rs1)
                ALU_SlcB = 2'b01; // Immediate
                ALUOp    = 2'b11; // I-type decode (funct3/funct7_5)
            end
            EXECLUI: begin
                ALU_SlcA = 2'b11; // Selects 32'h0000_0000 in RISC_Core.v
                ALU_SlcB = 2'b01; // U-type Immediate
                ALUOp = 2'b00; // ADD: 0 + Imm_Out into ALUOut
            end
            ALUWB: begin
                Res  = 2'b00; // Route ALUOut to RegFile
                RegWrite = 1'b1;  // Write ALUOut to rd (also writes OldPC+4 for JAL)
            end
            BRANCH: begin
                ALU_SlcA = 2'b10; // Register A (rs1)
                ALU_SlcB = 2'b00; // Register B (rs2)
                ALUOp = 2'b01; // SUB/Compare rs1 and rs2
                Res = 2'b00; // Route precomputed ALUOut (OldPC + Imm) to PC
                PCWrite_Cond = 1'b1;  // Update PC only if branch condition is true
            end
            JAL: begin
                ALU_SlcA = 2'b01; // OldPC
                ALU_SlcB = 2'b10; // Constant 4
                ALUOp = 2'b00; // ADD: compute OldPC + 4 into ALUOut for ALUWB
                Res  = 2'b00; // Route precomputed ALUOut (OldPC + Imm) to PC now
                PCWrite  = 1'b1;  // Jump PC <= OldPC + Imm
            end
            JALR_ADR: begin
                ALU_SlcA = 2'b10; // Register A (rs1)
                ALU_SlcB = 2'b01; // I-type Immediate
                ALUOp = 2'b00; // ADD: rs1 + Imm into ALUOut
            end
            default: ; // Defaults already assigned above
        endcase
    end
endmodule
