module memory
#(
  parameter MEM_WORDS = 16384
)
(
  input  logic        clk_i,
  input  logic        req_i,
  output logic        gnt_o,
  output logic        rvalid_o,
  input  logic [31:0] addr_i,
  output logic [31:0] rdata_o,

  input  logic        we_i,
  input  logic [31:0] wdata_i
);

  //------------------------------------------------------------
  // Memory array
  //------------------------------------------------------------
  logic [31:0] mem [0:MEM_WORDS-1];

  //------------------------------------------------------------
  // Address conversion
  //------------------------------------------------------------
  wire [13:0] word_addr;

  assign word_addr = addr_i[15:2];

  //------------------------------------------------------------
  // Load program
  //------------------------------------------------------------
  initial begin
    $display("Loading program...");
    $readmemh("../sw/program.hex", mem);

    $display("mem[0]  = %08x", mem[0]);
    $display("mem[1]  = %08x", mem[1]);
    $display("mem[2]  = %08x", mem[2]);
    $display("mem[3]  = %08x", mem[3]);
    $display("mem[4]  = %08x", mem[4]);
    $display("mem[5]  = %08x", mem[5]);
    $display("mem[6]  = %08x", mem[6]);
    $display("mem[7]  = %08x", mem[7]);
    $display("mem[8]  = %08x", mem[8]);
    $display("mem[9]  = %08x", mem[9]);
    $display("mem[10] = %08x", mem[10]);
    $display("mem[11] = %08x", mem[11]);
    $display("mem[12] = %08x", mem[12]);
    $display("mem[13] = %08x", mem[13]);
  end

  //------------------------------------------------------------
  // OBI-like interface
  //------------------------------------------------------------
  assign gnt_o = req_i;

  always_ff @(posedge clk_i) begin
    rvalid_o <= req_i;

    if (req_i)
      rdata_o <= mem[word_addr];

    if (req_i && we_i)
      mem[word_addr] <= wdata_i;
  end

endmodule