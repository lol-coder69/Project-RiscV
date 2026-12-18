
module RISCV_Core #(
    parameter INIT_FILE = "program.hex"
)(
    input  wire        clk,
    input  wire        rst,
    // Optional debug/observation outputs (useful for waveforms or FPGA LEDs)
    output wire [31:0] dbg_pc,
    output wire [31:0] dbg_ir,
    output wire [31:0] dbg_result,
    output wire dbg_mem_write,
    output wire [31:0] dbg_mem_addr,
    output wire [31:0] dbg_mem_wdata
);
    // Internal Datapath Wires & Multicycle Registers
    wire [31:0] PC;
    wire [31:0] ReadData;
    wire [31:0] Imm_Out;
    wire [31:0] DataRead1, DataRead2;
    wire [31:0] ALUResult, MulResult, ExecResult;
    reg  [31:0] OldPC; // Holds address of the currently executing instruction
    reg  [31:0] IR; // Instruction Register
    reg  [31:0] MDR; // Memory Data Register
    reg  [31:0] A;  // Latched rs1 value
    reg  [31:0] B; // Latched rs2 value
    reg  [31:0] ALUOut; // Latched ALU / RV32M output
    reg  [31:0] SrcA;
    reg  [31:0] SrcB;
    reg  [31:0] Result;
    wire [31:0] MemAddr;

    // Control Signals
    wire PCWrite;
    wire PCWrite_Cond;
    wire AddrSlc;
    wire MemWrite;
    wire IRWrite;
    wire [1:0]  Res;
    wire [1:0]  ALU_SlcA;
    wire [1:0]  ALU_SlcB;
    wire  RegWrite;
    wire [1:0]  ALUOp;

    // ALU Decoder & Flags
    wire [6:0]ALU_control;
    wire select_Multi;
    wire zf, sf, cf, lt, gt, ult, ugt;

    // Branch Evaluation
    reg BranchTaken;
    wire PCEn;
    assign PCEn = PCWrite | (PCWrite_Cond & BranchTaken); //Program Counter (uses updated PC32 without unused PC_enable port)

    PC32 u_pc (
        .Clock    (clk),
        .RST      (rst),
        .PC_write (PCEn),
        .PC_in    (Result),
        .PC_out   (PC)
    );
    assign MemAddr = (AddrSlc == 1'b0) ? PC : Result; //Unified Instruction & Data Memory
    Memory #(
        .ADDR_BITS (10),
        .INIT_FILE (INIT_FILE)
    ) u_mem (
        .clk       (clk),
        .MemWrite  (MemWrite),
        .Addr      (MemAddr),
        .WriteData (B),
        .ReadData  (ReadData)
    );
    
    always @(posedge clk) begin // Instruction Register & OldPC (both gated by IRWrite in FETCH)
        if (rst) begin
            IR    <= 32'h0000_0000;
            OldPC <= 32'h0000_0000;
        end else if (IRWrite) begin
            IR    <= ReadData;
            OldPC <= PC;
        end
    end
   
    ControlUnit u_ctrl (  // Main Control Unit & Immediate Generator
        .clk          (clk),
        .rst          (rst),
        .opcode       (IR[6:0]),
        .PCWrite      (PCWrite),
        .PCWrite_Cond (PCWrite_Cond),
        .AddrSlc      (AddrSlc),
        .MemWrite     (MemWrite),
        .IRWrite      (IRWrite),
        .Res          (Res),
        .ALU_SlcA     (ALU_SlcA),
        .ALU_SlcB     (ALU_SlcB),
        .RegWrite     (RegWrite),
        .ALUOp        (ALUOp)
    );

    ImmGenerator u_immgen (
        .instruct (IR),
        .Imm_Out  (Imm_Out)
    );
    
    regFile32 u_regfile ( // Register File (32 x 32-bit, x0 hardwired to 0)
        .ReadReg1      (IR[19:15]),
        .ReadReg2      (IR[24:20]),
        .WriteReg      (IR[11:7]),
        .WriteData     (Result),
        .DataRead1     (DataRead1),
        .DataRead2     (DataRead2),
        .RegisterWrite (RegWrite),
        .Clock         (clk)
    );
    
    always @(posedge clk) begin // Intermediate Multicycle Registers (A, B, MDR, ALUOut)
        if (rst) begin
            A      <= 32'h0000_0000;
            B      <= 32'h0000_0000;
            MDR    <= 32'h0000_0000;
            ALUOut <= 32'h0000_0000;
        end else begin
            A      <= DataRead1;
            B      <= DataRead2;
            MDR    <= ReadData;
            ALUOut <= ExecResult;
        end
    end
    
    always @(*) begin // ALU Operand Multiplexers
        case (ALU_SlcA)
            2'b00:   SrcA = PC;
            2'b01:   SrcA = OldPC;
            2'b10:   SrcA = A;
            default: SrcA = 32'h0000_0000;
        endcase
    end

    always @(*) begin
        case (ALU_SlcB)
            2'b00:   SrcB = B;
            2'b01:   SrcB = Imm_Out;
            2'b10:   SrcB = 32'd4;
            default: SrcB = 32'h0000_0000;
        endcase
    end

    ALUDecoder u_aludec (  //ALU Decoder, RV32I ALU, and RV32M Multiplier/Divider
        .ALUOp        (ALUOp),
        .func3        (IR[14:12]),
        .func7_5      (IR[30]),
        .func7_0      (IR[25]),
        .ALU_control  (ALU_control),
        .select_Multi (select_Multi)
    );  
    alu32bit u_alu (
        .a      (SrcA),
        .b      (SrcB),
        .opcode (ALU_control),
        .res    (ALUResult),
        .zf     (zf),
        .sf     (sf),
        .cf     (cf),
        .lt     (lt),
        .gt     (gt),
        .ult    (ult),
        .ugt    (ugt)
    );
    RV32M u_rv32m (
        .rv32m_in (IR[14:12]),
        .op1      (SrcA),
        .op2      (SrcB),
        .res      (MulResult)
    );
    assign ExecResult = select_Multi ? MulResult : ALUResult; // Select RV32M result only during EXECR when funct7[0] == 1
    always @(*) begin  // Branch Condition Evaluator (all 6 RV32I B-type instructions)
        case (IR[14:12])
            3'b000:  BranchTaken = zf;    // BEQ:  rs1 == rs2
            3'b001:  BranchTaken = ~zf;   // BNE:  rs1 != rs2
            3'b100:  BranchTaken = lt;    // BLT:  rs1 <  rs2 (signed)
            3'b101:  BranchTaken = ~lt;   // BGE:  rs1 >= rs2 (signed)
            3'b110:  BranchTaken = ult;   // BLTU: rs1 <  rs2 (unsigned)
            3'b111:  BranchTaken = ~ult;  // BGEU: rs1 >= rs2 (unsigned)
            default: BranchTaken = 1'b0;
        endcase
    end
    
    always @(*) begin  // Result Multiplexer (feeds PC_in, MemAddr, and RegFile WriteData)
        case (Res)
            2'b00:   Result = ALUOut;
            2'b01:   Result = MDR;
            2'b10:   Result = ExecResult;
            default: Result = 32'h0000_0000;
        endcase
    end

    // Debug taps
    assign dbg_pc  = PC;
    assign dbg_ir  = IR;
    assign dbg_result  = Result;
    assign dbg_mem_write = MemWrite;
    assign dbg_mem_addr  = MemAddr;
    assign dbg_mem_wdata = B;
endmodule
