`timescale 1ns/1ps     //time unit / time precision
module tb;

  //------------------------------------------------------------
  // Clock period — change this one value to switch frequencies
  // e.g. 50 MHz → 20, 100 MHz → 10, 200 MHz → 5
  //------------------------------------------------------------
  localparam int CLK_PERIOD_NS = 10; //100MHz

  //------------------------------------------------------------
  // Clock and Reset
  //------------------------------------------------------------
  logic clk;
  logic rst_n;
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end

  initial begin
    rst_n = 0;

    #100;
    rst_n = 1;

    // Wait for benchmark to complete or hit a safety timeout
    fork
      begin : wait_done
        wait(benchmark_done);
      end
      begin : timeout
        #500000; // 50,000 cycles — adjust to your program size
        $display("WARNING: Timeout reached before benchmark completed!");
      end
    join_any
    disable fork;

    #20; // let final signals settle

    $display("================================");
    $display("Simulation finished");

    if (benchmark_done) begin
      $display("Instruction cycles   : %0d",
           end_mcycle - start_mcycle);
      $display("Execution time (ns)  : %0d",
           (end_mcycle - start_mcycle) * CLK_PERIOD_NS);
    end

    $display("Instructions fetched : %0d",
         instr_count);
    $display("Result               : %08x",
         result_monitor);
    $display("================================");

    $finish;
  end

  //------------------------------------------------------------
  // Static configuration
  //------------------------------------------------------------
  logic [31:0] boot_addr; //address processor starts fetching from after reset. 
  logic [31:0] dm_exception_addr; // debug execption address
  logic [31:0] dm_halt_addr;//debug halt address
  logic [31:0] mhartid;//hardware thread ID
  logic [3:0]  mimpid_patch;//implementation patch ID
  logic [31:0] mtvec_addr;//machine trap vector base address

  //------------------------------------------------------------
  // Instruction Interface
  //------------------------------------------------------------
  // OBI for instruction fetches. (Open bus interface-Memory is slave and core is master)
  logic        instr_req;
  logic        instr_gnt;
  logic        instr_rvalid;
  logic [31:0] instr_addr;
  logic [1:0]  instr_memtype;
  logic [2:0]  instr_prot;
  logic        instr_dbg;
  logic [31:0] instr_rdata;
  logic        instr_err;

  //------------------------------------------------------------
  // Data Interface
  //------------------------------------------------------------
  logic        data_req;
  logic        data_gnt;
  logic        data_rvalid;
  logic [31:0] data_addr;
  logic [3:0]  data_be;
  logic        data_we;
  logic [31:0] data_wdata;
  logic [1:0]  data_memtype;
  logic [2:0]  data_prot;
  logic        data_dbg;
  logic [5:0]  data_atop;
  logic [31:0] data_rdata;
  logic        data_err;
  logic        data_exokay;

  //------------------------------------------------------------
  // Misc
  //------------------------------------------------------------
  logic [63:0] mcycle;

  // time_i: converts simulation time to cycle count.
  // Divides by CLK_PERIOD_NS so it stays correct at any frequency.
  logic [63:0] time_i;
  assign time_i = $time / CLK_PERIOD_NS;

  logic [31:0] irq;
  logic        wu_wfe;

  logic        clic_irq;
  logic [4:0]  clic_irq_id;
  logic [7:0]  clic_irq_level;
  logic [1:0]  clic_irq_priv;
  logic        clic_irq_shv;

  logic        fencei_flush_req;
  logic        fencei_flush_ack;

  logic        debug_req;
  logic        debug_havereset;
  logic        debug_running;
  logic        debug_halted;
  logic        debug_pc_valid;
  logic [31:0] debug_pc;

  logic        fetch_enable;
  logic        core_sleep;

  //------------------------------------------------------------
  // Measurement — mcycle only (hardware counter inside DUT)
  // start captured on first instruction fetch (core actually running)
  // end   captured when program stores result to 0x2000
  //------------------------------------------------------------
  logic [63:0] start_mcycle;
  logic [63:0] end_mcycle;

  longint      instr_count;     // instruction fetches during benchmark

  bit          benchmark_started;
  bit          benchmark_done;

  logic [31:0] result_monitor;

  //------------------------------------------------------------
  // XIF Interface
  //------------------------------------------------------------
  cv32e40x_if_xif xif();

  //------------------------------------------------------------
  // Memory
  //------------------------------------------------------------
  memory mem (
    .clk_i    (clk),
    .req_i    (instr_req),
    .gnt_o    (instr_gnt),
    .rvalid_o (instr_rvalid),
    .addr_i   (instr_addr),
    .rdata_o  (instr_rdata),
    .we_i      (1'b0),
    .wdata_i   ('0)
  );

  //------------------------------------------------------------
  // Data bus handshake — zero wait states
  //------------------------------------------------------------
  assign data_gnt = data_req;

  //------------------------------------------------------------
  // Instruction counter
  // Counts fetches only while benchmark is running
  //------------------------------------------------------------
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      instr_count <= 0;
    else if (instr_req && benchmark_started && !benchmark_done)
      instr_count <= instr_count + 1;
  end

  //------------------------------------------------------------
  // Data bus — reset handling + load/store logic
  //------------------------------------------------------------
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data_rvalid <= 0;
      data_rdata  <= 0;
    end else begin
      data_rvalid <= data_req;

      if (data_req)
        data_rdata <= mem.mem[data_addr[15:2]];

      if (data_req && data_we) begin
        $display(
          "STORE addr=%08x index=%0d data=%08x",
          data_addr,
          data_addr[15:2],
          data_wdata
        );
        mem.mem[data_addr[15:2]] <= data_wdata;
      end
    end
  end

  //------------------------------------------------------------
  // Default tie-offs
  //------------------------------------------------------------
  initial begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb);

    boot_addr         = 32'h00000000;
    dm_exception_addr = 32'h1A110800;
    dm_halt_addr      = 32'h1A110000;
    mhartid           = 32'h0;
    mimpid_patch      = 4'h0;
    mtvec_addr        = 32'h0;

    irq               = '0;
    wu_wfe            = 1'b0;

    clic_irq          = 1'b0;
    clic_irq_id       = '0;
    clic_irq_level    = '0;
    clic_irq_priv     = '0;
    clic_irq_shv      = '0;

    fencei_flush_ack  = 1'b1;

    debug_req         = 1'b0;
    fetch_enable      = 1'b1;

    instr_err         = 1'b0;

    // data_rvalid/data_rdata owned by always_ff above
    data_err          = 1'b0;
    data_exokay       = 1'b0;

    instr_count       = 0;
    start_mcycle      = 0;
    end_mcycle        = 0;
    benchmark_started = 0;
    benchmark_done    = 0;
  end

  //------------------------------------------------------------
  // Benchmark START — triggered by first instruction fetch.
  // This is the earliest moment the core is actually executing,
  // so mcycle here reflects true instruction processing time only,
  // with no reset-deassert overhead included.
  //------------------------------------------------------------
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      benchmark_started <= 0;
      start_mcycle      <= 0;
    end else if (!benchmark_started && instr_req) begin
      start_mcycle      <= mcycle;
      benchmark_started <= 1;
    end
  end

  //------------------------------------------------------------
  // Benchmark END — triggered when program stores its result
  // to address 0x2000. end_mcycle - start_mcycle is the exact
  // number of processor cycles spent executing instructions.
  //------------------------------------------------------------
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      end_mcycle     <= 0;
      benchmark_done <= 0;
    end else if (!benchmark_done &&
                 data_req &&
                 data_we &&
                 data_addr == 32'h00002000)
    begin
      end_mcycle     <= mcycle;
      benchmark_done <= 1;

      $display("================================");
      $display("BENCHMARK COMPLETE");
      $display("Instruction cycles : %0d",
             mcycle - start_mcycle);
      $display("Execution time     : %0d ns",
             (mcycle - start_mcycle) * CLK_PERIOD_NS);
      $display("Instructions fetched: %0d",
             instr_count);
      $display("Result             : %08x",
             data_wdata);
      $display("================================");
    end
  end

  //------------------------------------------------------------
  // DUT
  //------------------------------------------------------------
  cv32e40x_core dut (
    .clk_i                 (clk),
    .rst_ni                (rst_n),
    .scan_cg_en_i          (1'b0),

    .boot_addr_i           (boot_addr),
    .dm_exception_addr_i   (dm_exception_addr),
    .dm_halt_addr_i        (dm_halt_addr),
    .mhartid_i             (mhartid),
    .mimpid_patch_i        (mimpid_patch),
    .mtvec_addr_i          (mtvec_addr),

    .instr_req_o           (instr_req),
    .instr_gnt_i           (instr_gnt),
    .instr_rvalid_i        (instr_rvalid),
    .instr_addr_o          (instr_addr),
    .instr_memtype_o       (instr_memtype),
    .instr_prot_o          (instr_prot),
    .instr_dbg_o           (instr_dbg),
    .instr_rdata_i         (instr_rdata),
    .instr_err_i           (instr_err),

    .data_req_o            (data_req),
    .data_gnt_i            (data_gnt),
    .data_rvalid_i         (data_rvalid),
    .data_addr_o           (data_addr),
    .data_be_o             (data_be),
    .data_we_o             (data_we),
    .data_wdata_o          (data_wdata),
    .data_memtype_o        (data_memtype),
    .data_prot_o           (data_prot),
    .data_dbg_o            (data_dbg),
    .data_atop_o           (data_atop),
    .data_rdata_i          (data_rdata),
    .data_err_i            (data_err),
    .data_exokay_i         (data_exokay),

    .mcycle_o              (mcycle),
    .time_i                (time_i),

    .xif_compressed_if     (xif),
    .xif_issue_if          (xif),
    .xif_commit_if         (xif),
    .xif_mem_if            (xif),
    .xif_mem_result_if     (xif),
    .xif_result_if         (xif),

    .irq_i                 (irq),
    .wu_wfe_i              (wu_wfe),

    .clic_irq_i            (clic_irq),
    .clic_irq_id_i         (clic_irq_id),
    .clic_irq_level_i      (clic_irq_level),
    .clic_irq_priv_i       (clic_irq_priv),
    .clic_irq_shv_i        (clic_irq_shv),

    .fencei_flush_req_o    (fencei_flush_req),
    .fencei_flush_ack_i    (fencei_flush_ack),

    .debug_req_i           (debug_req),
    .debug_havereset_o     (debug_havereset),
    .debug_running_o       (debug_running),
    .debug_halted_o        (debug_halted),
    .debug_pc_valid_o      (debug_pc_valid),
    .debug_pc_o            (debug_pc),

    .fetch_enable_i        (fetch_enable),
    .core_sleep_o          (core_sleep)
  );

  //------------------------------------------------------------
  // Debug prints
  //------------------------------------------------------------
  /*
  always @(posedge clk) begin
    if (rst_n) begin
      $display(
        "t=%0t pc=%08x insn=%08x",
        $time,
        instr_addr,
        instr_rdata
      );
    end
  end
  */

  always @(posedge clk) begin
    if (rst_n && data_req) begin
      $display(
        "DATA we=%0d addr=%08x wdata=%08x rdata=%08x",
        data_we,
        data_addr,
        data_wdata,
        data_rdata
      );
    end
  end

  assign result_monitor = mem.mem[32'h2000 >> 2];

endmodule