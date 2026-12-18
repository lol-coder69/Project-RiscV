module Memory #(
parameter addr_bits = 10,
parameter init_file = "program.hex"
)
( input wire clk,
input wire Mem_write, //Memory Write
input wire [31:0] addr, //byte address from PC or ALU
input wire [31:0] wrData, //write data from Register
input wire [31:0] rdData //read data(32 bit word read out)
);
localparam MemoryDepth = (1 << addr_bits);
reg[31:0] memory [0:MemoryDepth - 1];
integer i;
wire[addr_bits-1:0] wordAddr = addr[addr_bits+1:2];

initial begin //initialize memory to Zero then load compiled Machine code
for(i=0; i<MemoryDepth; i= i+1)begin
memory[i] = 32'h0000_0000;
end
$readmemh(init_file, memory);
end
always @(posedge clk) begin
if(Mem_write) begin
memory[wordAddr] <= wrData;
end
end
assign rdData = memory[wordAddr];
endmodule
