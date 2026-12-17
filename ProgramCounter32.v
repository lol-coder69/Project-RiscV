module PC32(
input [31:0] PC_in,
output reg [31:0] PC_out,
input Clock,
input RST,
input PC_write,
input PC_enable
);

always @(posedge Clock)begin
//program counter always updates it result at rising edge of the clock
//synchronous reset and gated PC update
if(RST)begin
PC_out <= 32'h00000000;
end
else if(PC_write)begin
PC_out <= PC_in;
end
end
endmodule
