
module Memory #(
parameter ADDR_BITS = 10,
parameter INIT_FILE = "program.hex"
)
( input wire clk,
input wire MemWrite, //Memory Write
input wire [31:0] Addr, //byte address from PC or ALU
input wire [31:0] WriteData, //write data from Register
output wire [31:0] ReadData //read data(32 bit word read out)
);
localparam MemoryDepth = (1 << ADDR_BITS);
reg[31:0] memory [0:MemoryDepth - 1];
integer i;
wire[ADDR_BITS-1:0] wordAddr = Addr[ADDR_BITS+1:2];

initial begin //initialize memory to Zero then load compiled Machine code
for(i=0; i<MemoryDepth; i= i+1)begin
memory[i] = 32'h0000_0000;
end
$readmemh(INIT_FILE, memory);
end
always @(posedge clk) begin
if(MemWrite) begin
memory[wordAddr] <= WriteData;
end
end
assign ReadData = memory[wordAddr];
endmodule
