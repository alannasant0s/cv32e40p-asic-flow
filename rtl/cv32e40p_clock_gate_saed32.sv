module cv32e40p_clock_gate (
    input  logic clk_i,
    input  logic en_i,
    input  logic scan_cg_en_i,
    output logic clk_o
);

`ifdef VT_LVT
  CGLPPRX2_LVT u_icg (.CLK(clk_i), .EN(en_i), .SE(scan_cg_en_i), .GCLK(clk_o));
`elsif VT_HVT
  CGLPPRX2_HVT u_icg (.CLK(clk_i), .EN(en_i), .SE(scan_cg_en_i), .GCLK(clk_o));
`else
  CGLPPRX2_RVT u_icg (.CLK(clk_i), .EN(en_i), .SE(scan_cg_en_i), .GCLK(clk_o));
`endif

endmodule
