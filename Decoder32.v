module ALUDecoder(
    input wire [1:0] ALUOp,       // From Main Control Unit
    input wire [2:0] funct3,      // Instruction bits [14:12]
    input wire funct7_5,          // Instruction bit (used to distinguish ADD vs SUB, SRL vs SRA)
    output reg [6:0] ALUControl   // Goes to the 'opcode' input of ALU32bit.v
);

    always @(*) begin
        case (ALUOp)
            2'b00:ALUControl = 7'b00_00011; // Memory / Fetch (Force ADD)
            2'b01:ALUControl = 7'b00_00111; // Branch (Force SUBTRACT to use the zero flag)
            
            2'b10: begin // R-Type or I-Type
                case (funct3)
                    3'b000: begin
                        if (funct7_5) ALUControl = 7'b00_00111; // SUB
                        else          ALUControl = 7'b00_00011; // ADD
                    end
                    3'b100:ALUControl = 7'b11_11111; // XOR
                    3'b110:ALUControl = 7'b11_11100; // OR
                    3'b111:ALUControl = 7'b11_11000; // AND  
                    3'b001:ALUControl = 7'b10_00000; // SLL (Shift Left Logical)
                    3'b101:begin
                        if (funct7_5) 
                            ALUControl = 7'b01_00000; // SRA (Shift Right Arithmetic)
                        else          
                            ALUControl = 7'b10_00001; // SRL (Shift Right Logical)
                    end
                    default: ALUControl = 7'b00_00000; 
                endcase
            end
            default: ALUControl = 7'b00_00000;
        endcase
    end
endmodule
