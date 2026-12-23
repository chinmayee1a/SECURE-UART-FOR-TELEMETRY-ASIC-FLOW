`timescale 1ns/1ps
/*
MIT License

Copyright (c) 2026 Chinmayee Narayan

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
*/

// EDA Playground synthesis source. Simulation assertions live in the original RTL.

// aes128.sv
//==============================================================
// AES-128 with two stages per round. The result is valid on ready.
module aes128_encrypt (
    input  logic         clk,
    input  logic         reset,
    input  logic         start,
    input  logic [127:0] plaintext,
    input  logic [127:0] key,
    output logic [127:0] ciphertext,
    output logic         ready
);

    // AES-128 always has exactly 10 rounds.
    localparam logic [3:0] LAST_ROUND = 4'd10;

    //==============================================================
    // AES S-Box
    //==============================================================
    function automatic [7:0] sbox(input [7:0] a);
        begin
            case (a)
                8'h00: sbox=8'h63; 8'h01: sbox=8'h7c; 8'h02: sbox=8'h77; 8'h03: sbox=8'h7b;
                8'h04: sbox=8'hf2; 8'h05: sbox=8'h6b; 8'h06: sbox=8'h6f; 8'h07: sbox=8'hc5;
                8'h08: sbox=8'h30; 8'h09: sbox=8'h01; 8'h0a: sbox=8'h67; 8'h0b: sbox=8'h2b;
                8'h0c: sbox=8'hfe; 8'h0d: sbox=8'hd7; 8'h0e: sbox=8'hab; 8'h0f: sbox=8'h76;
                8'h10: sbox=8'hca; 8'h11: sbox=8'h82; 8'h12: sbox=8'hc9; 8'h13: sbox=8'h7d;
                8'h14: sbox=8'hfa; 8'h15: sbox=8'h59; 8'h16: sbox=8'h47; 8'h17: sbox=8'hf0;
                8'h18: sbox=8'had; 8'h19: sbox=8'hd4; 8'h1a: sbox=8'ha2; 8'h1b: sbox=8'haf;
                8'h1c: sbox=8'h9c; 8'h1d: sbox=8'ha4; 8'h1e: sbox=8'h72; 8'h1f: sbox=8'hc0;
                8'h20: sbox=8'hb7; 8'h21: sbox=8'hfd; 8'h22: sbox=8'h93; 8'h23: sbox=8'h26;
                8'h24: sbox=8'h36; 8'h25: sbox=8'h3f; 8'h26: sbox=8'hf7; 8'h27: sbox=8'hcc;
                8'h28: sbox=8'h34; 8'h29: sbox=8'ha5; 8'h2a: sbox=8'he5; 8'h2b: sbox=8'hf1;
                8'h2c: sbox=8'h71; 8'h2d: sbox=8'hd8; 8'h2e: sbox=8'h31; 8'h2f: sbox=8'h15;
                8'h30: sbox=8'h04; 8'h31: sbox=8'hc7; 8'h32: sbox=8'h23; 8'h33: sbox=8'hc3;
                8'h34: sbox=8'h18; 8'h35: sbox=8'h96; 8'h36: sbox=8'h05; 8'h37: sbox=8'h9a;
                8'h38: sbox=8'h07; 8'h39: sbox=8'h12; 8'h3a: sbox=8'h80; 8'h3b: sbox=8'he2;
                8'h3c: sbox=8'heb; 8'h3d: sbox=8'h27; 8'h3e: sbox=8'hb2; 8'h3f: sbox=8'h75;
                8'h40: sbox=8'h09; 8'h41: sbox=8'h83; 8'h42: sbox=8'h2c; 8'h43: sbox=8'h1a;
                8'h44: sbox=8'h1b; 8'h45: sbox=8'h6e; 8'h46: sbox=8'h5a; 8'h47: sbox=8'ha0;
                8'h48: sbox=8'h52; 8'h49: sbox=8'h3b; 8'h4a: sbox=8'hd6; 8'h4b: sbox=8'hb3;
                8'h4c: sbox=8'h29; 8'h4d: sbox=8'he3; 8'h4e: sbox=8'h2f; 8'h4f: sbox=8'h84;
                8'h50: sbox=8'h53; 8'h51: sbox=8'hd1; 8'h52: sbox=8'h00; 8'h53: sbox=8'hed;
                8'h54: sbox=8'h20; 8'h55: sbox=8'hfc; 8'h56: sbox=8'hb1; 8'h57: sbox=8'h5b;
                8'h58: sbox=8'h6a; 8'h59: sbox=8'hcb; 8'h5a: sbox=8'hbe; 8'h5b: sbox=8'h39;
                8'h5c: sbox=8'h4a; 8'h5d: sbox=8'h4c; 8'h5e: sbox=8'h58; 8'h5f: sbox=8'hcf;
                8'h60: sbox=8'hd0; 8'h61: sbox=8'hef; 8'h62: sbox=8'haa; 8'h63: sbox=8'hfb;
                8'h64: sbox=8'h43; 8'h65: sbox=8'h4d; 8'h66: sbox=8'h33; 8'h67: sbox=8'h85;
                8'h68: sbox=8'h45; 8'h69: sbox=8'hf9; 8'h6a: sbox=8'h02; 8'h6b: sbox=8'h7f;
                8'h6c: sbox=8'h50; 8'h6d: sbox=8'h3c; 8'h6e: sbox=8'h9f; 8'h6f: sbox=8'ha8;
                8'h70: sbox=8'h51; 8'h71: sbox=8'ha3; 8'h72: sbox=8'h40; 8'h73: sbox=8'h8f;
                8'h74: sbox=8'h92; 8'h75: sbox=8'h9d; 8'h76: sbox=8'h38; 8'h77: sbox=8'hf5;
                8'h78: sbox=8'hbc; 8'h79: sbox=8'hb6; 8'h7a: sbox=8'hda; 8'h7b: sbox=8'h21;
                8'h7c: sbox=8'h10; 8'h7d: sbox=8'hff; 8'h7e: sbox=8'hf3; 8'h7f: sbox=8'hd2;
                8'h80: sbox=8'hcd; 8'h81: sbox=8'h0c; 8'h82: sbox=8'h13; 8'h83: sbox=8'hec;
                8'h84: sbox=8'h5f; 8'h85: sbox=8'h97; 8'h86: sbox=8'h44; 8'h87: sbox=8'h17;
                8'h88: sbox=8'hc4; 8'h89: sbox=8'ha7; 8'h8a: sbox=8'h7e; 8'h8b: sbox=8'h3d;
                8'h8c: sbox=8'h64; 8'h8d: sbox=8'h5d; 8'h8e: sbox=8'h19; 8'h8f: sbox=8'h73;
                8'h90: sbox=8'h60; 8'h91: sbox=8'h81; 8'h92: sbox=8'h4f; 8'h93: sbox=8'hdc;
                8'h94: sbox=8'h22; 8'h95: sbox=8'h2a; 8'h96: sbox=8'h90; 8'h97: sbox=8'h88;
                8'h98: sbox=8'h46; 8'h99: sbox=8'hee; 8'h9a: sbox=8'hb8; 8'h9b: sbox=8'h14;
                8'h9c: sbox=8'hde; 8'h9d: sbox=8'h5e; 8'h9e: sbox=8'h0b; 8'h9f: sbox=8'hdb;
                8'ha0: sbox=8'he0; 8'ha1: sbox=8'h32; 8'ha2: sbox=8'h3a; 8'ha3: sbox=8'h0a;
                8'ha4: sbox=8'h49; 8'ha5: sbox=8'h06; 8'ha6: sbox=8'h24; 8'ha7: sbox=8'h5c;
                8'ha8: sbox=8'hc2; 8'ha9: sbox=8'hd3; 8'haa: sbox=8'hac; 8'hab: sbox=8'h62;
                8'hac: sbox=8'h91; 8'had: sbox=8'h95; 8'hae: sbox=8'he4; 8'haf: sbox=8'h79;
                8'hb0: sbox=8'he7; 8'hb1: sbox=8'hc8; 8'hb2: sbox=8'h37; 8'hb3: sbox=8'h6d;
                8'hb4: sbox=8'h8d; 8'hb5: sbox=8'hd5; 8'hb6: sbox=8'h4e; 8'hb7: sbox=8'ha9;
                8'hb8: sbox=8'h6c; 8'hb9: sbox=8'h56; 8'hba: sbox=8'hf4; 8'hbb: sbox=8'hea;
                8'hbc: sbox=8'h65; 8'hbd: sbox=8'h7a; 8'hbe: sbox=8'hae; 8'hbf: sbox=8'h08;
                8'hc0: sbox=8'hba; 8'hc1: sbox=8'h78; 8'hc2: sbox=8'h25; 8'hc3: sbox=8'h2e;
                8'hc4: sbox=8'h1c; 8'hc5: sbox=8'ha6; 8'hc6: sbox=8'hb4; 8'hc7: sbox=8'hc6;
                8'hc8: sbox=8'he8; 8'hc9: sbox=8'hdd; 8'hca: sbox=8'h74; 8'hcb: sbox=8'h1f;
                8'hcc: sbox=8'h4b; 8'hcd: sbox=8'hbd; 8'hce: sbox=8'h8b; 8'hcf: sbox=8'h8a;
                8'hd0: sbox=8'h70; 8'hd1: sbox=8'h3e; 8'hd2: sbox=8'hb5; 8'hd3: sbox=8'h66;
                8'hd4: sbox=8'h48; 8'hd5: sbox=8'h03; 8'hd6: sbox=8'hf6; 8'hd7: sbox=8'h0e;
                8'hd8: sbox=8'h61; 8'hd9: sbox=8'h35; 8'hda: sbox=8'h57; 8'hdb: sbox=8'hb9;
                8'hdc: sbox=8'h86; 8'hdd: sbox=8'hc1; 8'hde: sbox=8'h1d; 8'hdf: sbox=8'h9e;
                8'he0: sbox=8'he1; 8'he1: sbox=8'hf8; 8'he2: sbox=8'h98; 8'he3: sbox=8'h11;
                8'he4: sbox=8'h69; 8'he5: sbox=8'hd9; 8'he6: sbox=8'h8e; 8'he7: sbox=8'h94;
                8'he8: sbox=8'h9b; 8'he9: sbox=8'h1e; 8'hea: sbox=8'h87; 8'heb: sbox=8'he9;
                8'hec: sbox=8'hce; 8'hed: sbox=8'h55; 8'hee: sbox=8'h28; 8'hef: sbox=8'hdf;
                8'hf0: sbox=8'h8c; 8'hf1: sbox=8'ha1; 8'hf2: sbox=8'h89; 8'hf3: sbox=8'h0d;
                8'hf4: sbox=8'hbf; 8'hf5: sbox=8'he6; 8'hf6: sbox=8'h42; 8'hf7: sbox=8'h68;
                8'hf8: sbox=8'h41; 8'hf9: sbox=8'h99; 8'hfa: sbox=8'h2d; 8'hfb: sbox=8'h0f;
                8'hfc: sbox=8'hb0; 8'hfd: sbox=8'h54; 8'hfe: sbox=8'hbb; 8'hff: sbox=8'h16;
                default: sbox=8'h00;
            endcase
        end
    endfunction

    //==============================================================
    // SubBytes
    //==============================================================
    function automatic [127:0] subbytes(input [127:0] in_state);
        integer i;
        begin
            for (i = 0; i < 16; i = i + 1)
                subbytes[127-8*i -: 8] = sbox(in_state[127-8*i -: 8]);
        end
    endfunction

    //==============================================================
    // ShiftRows
    // AES state is stored column-wise:
    //   [ 0  4  8 12 ]
    //   [ 1  5  9 13 ]
    //   [ 2  6 10 14 ]
    //   [ 3  7 11 15 ]
    //==============================================================
    function automatic [127:0] shiftrows(input [127:0] in_state);
        integer r, c;
        integer src_c;
        begin
            for (r = 0; r < 4; r = r + 1) begin
                for (c = 0; c < 4; c = c + 1) begin
                    src_c = (c + r) % 4;
                    shiftrows[127-8*(4*c+r) -: 8] =
                        in_state[127-8*(4*src_c+r) -: 8];
                end
            end
        end
    endfunction

    //==============================================================
    // MixColumns  (multiply by 2 = xtime, multiply by 3 = xtime ^ a)
    //==============================================================
    function automatic [7:0] xtime(input [7:0] a);
        begin
            xtime = {a[6:0],1'b0} ^ (8'h1b & {8{a[7]}});
        end
    endfunction

    function automatic [127:0] mixcolumns(input [127:0] in_state);
        integer c;
        reg [7:0] a0, a1, a2, a3;
        begin
            for (c = 0; c < 4; c = c + 1) begin
                a0 = in_state[127-8*(4*c+0) -: 8];
                a1 = in_state[127-8*(4*c+1) -: 8];
                a2 = in_state[127-8*(4*c+2) -: 8];
                a3 = in_state[127-8*(4*c+3) -: 8];

                mixcolumns[127-8*(4*c+0) -: 8] = xtime(a0) ^ (xtime(a1) ^ a1) ^ a2 ^ a3;
                mixcolumns[127-8*(4*c+1) -: 8] = a0 ^ xtime(a1) ^ (xtime(a2) ^ a2) ^ a3;
                mixcolumns[127-8*(4*c+2) -: 8] = a0 ^ a1 ^ xtime(a2) ^ (xtime(a3) ^ a3);
                mixcolumns[127-8*(4*c+3) -: 8] = (xtime(a0) ^ a0) ^ a1 ^ a2 ^ xtime(a3);
            end
        end
    endfunction

    //==============================================================
    // AES-128 Key Expansion (one step per round)
    //==============================================================
    function automatic [7:0] rcon(input [3:0] round);
        begin
            case (round)
                4'd1:  rcon = 8'h01;
                4'd2:  rcon = 8'h02;
                4'd3:  rcon = 8'h04;
                4'd4:  rcon = 8'h08;
                4'd5:  rcon = 8'h10;
                4'd6:  rcon = 8'h20;
                4'd7:  rcon = 8'h40;
                4'd8:  rcon = 8'h80;
                4'd9:  rcon = 8'h1b;
                4'd10: rcon = 8'h36;
                default: rcon = 8'h00;
            endcase
        end
    endfunction

    function automatic [127:0] nextkey(
        input [127:0] previous_key,
        input [3:0]   round
    );
        reg [31:0] w0, w1, w2, w3;
        reg [31:0] t;
        reg [31:0] n0, n1, n2, n3;
        begin
            w0 = previous_key[127:96];
            w1 = previous_key[95:64];
            w2 = previous_key[63:32];
            w3 = previous_key[31:0];

            // RotWord + SubWord + Rcon
            t = {sbox(w3[23:16]),
                 sbox(w3[15:8]),
                 sbox(w3[7:0]),
                 sbox(w3[31:24])};

            t[31:24] = t[31:24] ^ rcon(round);

            n0 = w0 ^ t;
            n1 = w1 ^ n0;
            n2 = w2 ^ n1;
            n3 = w3 ^ n2;

            nextkey = {n0,n1,n2,n3};
        end
    endfunction

    //==============================================================
    // Datapath registers
    //==============================================================
    typedef enum logic [1:0] {IDLE, ROUND_PREP, ROUND_COMMIT} aes_phase_t;
    aes_phase_t phase;

    logic [127:0] state_q, round_key_q;
    logic [3:0] round_q;
    logic [127:0] shifted_q, next_key_q;
    logic final_round_q;
    logic [127:0] mixed_stage;

    // These pipeline registers are sampled only in ROUND_COMMIT. Avoid a
    // wide clock-enable mux on the stage between the two halves of the round.
    always_ff @(posedge clk) begin
        shifted_q <= shiftrows(subbytes(state_q));
        next_key_q <= nextkey(round_key_q, round_q);
        final_round_q <= (round_q == LAST_ROUND);
    end

    assign mixed_stage = mixcolumns(shifted_q);
    assign ciphertext = state_q;

    always_ff @(posedge clk) begin
        if (phase == IDLE && start) begin
            state_q <= plaintext ^ key;
            round_key_q <= key;
        end else if (phase == ROUND_COMMIT) begin
            state_q <= (final_round_q ? shifted_q : mixed_stage) ^ next_key_q;
            round_key_q <= next_key_q;
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            phase <= IDLE;
            round_q <= 4'd0;
            ready <= 1'b0;
        end else begin
            ready <= 1'b0;
            case (phase)
                IDLE: if (start) begin
                    round_q <= 4'd1;
                    phase <= ROUND_PREP;
                end
                ROUND_PREP: phase <= ROUND_COMMIT;
                ROUND_COMMIT: begin
                    if (final_round_q) begin
                        round_q <= 4'd0;
                        ready <= 1'b1;
                        phase <= IDLE;
                    end else begin
                        round_q <= round_q + 4'd1;
                        phase <= ROUND_PREP;
                    end
                end
                default: phase <= IDLE;
            endcase
        end
    end
endmodule

// ghash.sv
//==============================================================
// GHASH  --  digit-serial GF(2^128) multiply-accumulate
//==============================================================
//   y <- (y XOR block) * H      (GCM bit order, reduction R = E1 || 0^120)
//
// Architecture (changed from the earlier version):
//   The earlier version did the whole 128 x 128 multiply in one cycle
//   (about 0.6M area units in Genus). This version handles DIGIT bits of
//   the multiplier per clock, so one block takes 128/DIGIT cycles:
//
//     DIGIT = 8  -> 16 cycles per block   (default)
//     DIGIT = 16 ->  8 cycles per block
//     DIGIT = 128 -> 1 cycle (same as the old version)
//
//   Per cycle the logic is DIGIT conditional 128-bit XORs plus DIGIT
//   shift-and-reduce steps, so area and logic depth scale with DIGIT.
//   The algorithm is the same bit loop as before, split across cycles.
//
// Interface:
//   start  : one-cycle pulse, accepted when idle. Samples block_in.
//   first  : with start, begin a new hash (y treated as 0).
//   h      : must stay stable while busy.
//   done   : one-cycle pulse when y_out holds the new value.
//   y_out  : valid when not busy.
//==============================================================
module ghash #(
    parameter integer DIGIT = 8            // must divide 128
)(
    input  logic         clk,
    input  logic         rst_n,
    input  logic         start,
    input  logic         first,
    input  logic [127:0] h,
    input  logic [127:0] block_in,
    output logic [127:0] y_out,
    output logic         busy,
    output logic         done
);
    localparam integer       STEPS = 128 / DIGIT;
    localparam integer       CW    = (STEPS > 1) ? $clog2(STEPS) : 1;
    localparam logic [127:0] R     = 128'he1000000000000000000000000000000;

    // y_out doubles as the product accumulator z: it is cleared when a
    // block starts (after its old value has been captured into x_q).
    logic [127:0] x_q;      // multiplier bits still to process (MSB first)
    logic [127:0] v_q;      // H * alpha^k for the next bit
    logic [CW-1:0] cnt_q;

    logic [127:0] z_next, v_next;

    always_comb begin : digit_step
        logic [127:0] z, v;
        integer j;
        z = y_out;
        v = v_q;
        for (j = 0; j < DIGIT; j = j + 1) begin
            if (x_q[127-j])
                z = z ^ v;
            v = v[0] ? ((v >> 1) ^ R) : (v >> 1);
        end
        z_next = z;
        v_next = v;
    end

    // Datapath (no reset needed except y_out, which is a visible output)
    always_ff @(posedge clk) begin
        if (!busy && start) begin
            x_q <= first ? block_in : (y_out ^ block_in);
            v_q <= h;
        end
        else if (busy) begin
            x_q <= x_q << DIGIT;
            v_q <= v_next;
        end
    end

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            y_out <= 128'b0;
            busy  <= 1'b0;
            done  <= 1'b0;
            cnt_q <= '0;
        end
        else begin
            done <= 1'b0;
            if (!busy) begin
                if (start) begin
                    y_out <= 128'b0;     // z starts at 0
                    busy  <= 1'b1;
                    cnt_q <= '0;
                end
            end
            else begin
                y_out <= z_next;
                if (cnt_q == CW'(STEPS-1)) begin
                    busy <= 1'b0;
                    done <= 1'b1;
                end
                else begin
                    cnt_q <= cnt_q + 1'b1;
                end
            end
        end
    end
endmodule

// aes_gcm_128_ext.sv
//==============================================================
// AES-GCM-128 (fixed profile: 1 AAD block, 2 data blocks, 96-bit IV)
//==============================================================
// PPA-oriented structure:
//   * ONE iterative AES core (aes128_encrypt), used for four jobs in turn:
//       H = E(K,0) -> E(K,CTR1) -> E(K,CTR2) -> [GHASH] -> E(K,J0)
//   * ONE digit-serial GHASH unit (ghash), fed one block per handshake.
//   * No keystream, tag-mask or "work" copies: each AES result is used
//     the cycle it appears and folded straight into its final register.
//   * AES and GHASH inputs are selected by small muxes from a job/block
//     counter instead of 128-bit input registers.
//
// Registers kept: H (needed by GHASH for all four blocks), data_out0/1,
// tag, plus the AES core's state/key and GHASH's x/v/y.
//
// data_out0/1 meaning:
//   encrypt (decrypt_mode=0) : ciphertext blocks C1, C2
//   decrypt (decrypt_mode=1) : recovered plaintext, NOT yet authenticated.
//                              The caller must release it only if auth_ok.
//                              (secure_uart_top gates its outputs with
//                              plaintext_valid, which follows auth_ok.)
//
// Latency (DIGIT = 8): 4 AES jobs x 11 cycles + 4 GHASH blocks x 17 cycles
// + a few control cycles, roughly 115 cycles. One UART byte at any real
// baud rate takes far longer, so this is invisible at system level.
//==============================================================
module aes_gcm_128_ext #(
    parameter integer GHASH_DIGIT = 8
)(
    input  logic         clk,
    input  logic         reset,
    input  logic         start,
    input  logic         decrypt_mode,
    input  logic [127:0] key,
    input  logic [95:0]  iv,
    input  logic [127:0] aad_block,
    input  logic [127:0] plaintext0,
    input  logic [127:0] plaintext1,
    input  logic [127:0] received_ciphertext0,
    input  logic [127:0] received_ciphertext1,
    input  logic [127:0] received_tag,
    output logic [127:0] data_out0,
    output logic [127:0] data_out1,
    output logic [127:0] tag,
    output logic         auth_ok,
    output logic         done
);
    // len(A) = 128 bits, len(C) = 256 bits
    localparam logic [127:0] LENGTH_BLOCK = 128'h00000000000000800000000000000100;

    typedef enum logic [1:0] { S_IDLE, S_AES, S_GHASH } state_t;
    typedef enum logic [1:0] { J_H, J_CTR1, J_CTR2, J_J0 } job_t;

    state_t state;
    job_t   job;
    logic [1:0] blk;                    // GHASH block: 0 AAD, 1 C1, 2 C2, 3 lengths

    // ---------------- shared AES core ----------------
    logic         aes_start, aes_ready;
    logic [127:0] aes_pt, aes_ct;

    always_comb begin
        case (job)
            J_H:     aes_pt = 128'b0;
            J_CTR1:  aes_pt = {iv, 32'h00000002};
            J_CTR2:  aes_pt = {iv, 32'h00000003};
            default: aes_pt = {iv, 32'h00000001};     // J0
        endcase
    end

    aes128_encrypt aes_core (
        .clk(clk), .reset(reset), .start(aes_start),
        .plaintext(aes_pt), .key(key), .ciphertext(aes_ct), .ready(aes_ready)
    );

    // ---------------- GHASH ----------------
    logic         gh_start, gh_busy, gh_done;
    logic [127:0] gh_block, ghash_y, h_value;

    always_comb begin
        case (blk)
            2'd0:    gh_block = aad_block;
            2'd1:    gh_block = decrypt_mode ? received_ciphertext0 : data_out0;
            2'd2:    gh_block = decrypt_mode ? received_ciphertext1 : data_out1;
            default: gh_block = LENGTH_BLOCK;
        endcase
    end

    ghash #(.DIGIT(GHASH_DIGIT)) ghash_inst (
        .clk(clk), .rst_n(~reset), .start(gh_start), .first(blk == 2'd0),
        .h(h_value), .block_in(gh_block), .y_out(ghash_y),
        .busy(gh_busy), .done(gh_done)
    );

    // tag = E(K,J0) xor GHASH; computed the cycle the J0 job finishes
    logic [127:0] tag_calc;
    assign tag_calc = aes_ct ^ ghash_y;

    // ---------------- datapath registers (no reset) ----------------
    always_ff @(posedge clk) begin
        if (state == S_AES && aes_ready) begin
            case (job)
                J_H:    h_value   <= aes_ct;
                J_CTR1: data_out0 <= (decrypt_mode ? received_ciphertext0 : plaintext0) ^ aes_ct;
                J_CTR2: data_out1 <= (decrypt_mode ? received_ciphertext1 : plaintext1) ^ aes_ct;
                J_J0:   tag       <= tag_calc;
            endcase
        end
    end

    // ---------------- control ----------------
    always_ff @(posedge clk) begin
        if (reset) begin
            state     <= S_IDLE;
            job       <= J_H;
            blk       <= 2'd0;
            aes_start <= 1'b0;
            gh_start  <= 1'b0;
            auth_ok   <= 1'b0;
            done      <= 1'b0;
        end else begin
            aes_start <= 1'b0;
            gh_start  <= 1'b0;
            done      <= 1'b0;
            case (state)
                S_IDLE: begin
                    if (start) begin
                        auth_ok   <= 1'b0;
                        job       <= J_H;
                        aes_start <= 1'b1;
                        state     <= S_AES;
                    end
                end
                S_AES: begin
                    if (aes_ready) begin
                        case (job)
                            J_H:    begin job <= J_CTR1; aes_start <= 1'b1; end
                            J_CTR1: begin job <= J_CTR2; aes_start <= 1'b1; end
                            J_CTR2: begin blk <= 2'd0;   gh_start  <= 1'b1; state <= S_GHASH; end
                            J_J0: begin
                                auth_ok <= decrypt_mode && (received_tag == tag_calc);
                                done    <= 1'b1;
                                state   <= S_IDLE;
                            end
                        endcase
                    end
                end
                S_GHASH: begin
                    if (gh_done) begin
                        if (blk == 2'd3) begin
                            job       <= J_J0;
                            aes_start <= 1'b1;
                            state     <= S_AES;
                        end else begin
                            blk      <= blk + 2'd1;
                            gh_start <= 1'b1;
                        end
                    end
                end
                default: state <= S_IDLE;
            endcase
        end
    end
endmodule

// uart_tx from uart_fsm.sv
module uart_tx #(
    parameter integer CLK_FREQ  = 50_000_000,
    parameter integer BAUD_RATE = 115200
)(
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] data_in,
    input  logic       data_valid,
    output logic       tx,
    output logic       busy
);

    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam integer CW = (CLKS_PER_BIT > 1) ? $clog2(CLKS_PER_BIT) : 1;
    localparam logic [CW-1:0] LAST = CW'(CLKS_PER_BIT - 1);

    typedef enum logic [1:0] {
        IDLE  = 2'd0,
        START = 2'd1,
        DATA  = 2'd2,
        STOP  = 2'd3
    } tx_state_t;

    tx_state_t      state;
    logic [CW-1:0]  clk_count;
    logic [2:0]     bit_index;
    logic [7:0]     data_reg;

    // data register: loaded on request, no reset needed
    always_ff @(posedge clk)
        if (state == IDLE && data_valid) data_reg <= data_in;

    always_ff @(posedge clk) begin
        if (reset) begin
            state     <= IDLE;
            clk_count <= '0;
            bit_index <= 3'd0;
            tx        <= 1'b1;
            busy      <= 1'b0;
        end
        else begin
            case (state)
                IDLE: begin
                    tx        <= 1'b1;
                    busy      <= 1'b0;
                    clk_count <= '0;
                    bit_index <= 3'd0;
                    if (data_valid) begin
                        busy  <= 1'b1;
                        tx    <= 1'b0;
                        state <= START;
                    end
                end

                START: begin
                    tx <= 1'b0;
                    if (clk_count == LAST) begin
                        clk_count <= '0;
                        state     <= DATA;
                    end
                    else clk_count <= clk_count + 1'b1;
                end

                DATA: begin
                    tx <= data_reg[bit_index];
                    if (clk_count == LAST) begin
                        clk_count <= '0;
                        if (bit_index == 3'd7) state     <= STOP;
                        else                   bit_index <= bit_index + 3'd1;
                    end
                    else clk_count <= clk_count + 1'b1;
                end

                STOP: begin
                    tx <= 1'b1;
                    if (clk_count == LAST) begin
                        clk_count <= '0;
                        busy      <= 1'b0;
                        state     <= IDLE;
                    end
                    else clk_count <= clk_count + 1'b1;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule

// secure_uart_telemetry_tx.sv
// One-way temperature telemetry transmitter for a synchronous ASIC interface.
module secure_uart_telemetry_tx #(
    parameter int CLK_FREQ = 100_000_000,
    parameter int BAUD_RATE = 115_200,
    parameter int GHASH_DIGIT = 8
)(
    input  logic               clk,
    input  logic               reset,
    input  logic               sample_valid,
    output logic               sample_ready,
    input  logic [31:0]        sequence_number,
    input  logic [31:0]        timestamp_ms,
    input  logic signed [15:0]  temperature_centi_c,
    input  logic [15:0]        sensor_status,
    input  logic [31:0]        sensor_id,
    input  logic [127:0]       key,
    input  logic [95:0]        message_iv,
    output logic               uart_tx_line,
    output logic               packet_done
);
    localparam logic [6:0] LAST_COVERED = 7'd76;
    localparam logic [6:0] LAST_BYTE = 7'd78;
    typedef enum logic [2:0] {
        IDLE, ENCRYPT_START, ENCRYPT_WAIT, TX_REQUEST, TX_ACCEPT, TX_COMPLETE
    } state_t;
    state_t state;

    logic [127:0] key_q, aad_q, plaintext0_q, plaintext1_q;
    logic [95:0] iv_q;
    logic [127:0] ciphertext0, ciphertext1, tag;
    logic gcm_start, gcm_done;
    logic [6:0] byte_index;
    logic [15:0] tx_crc;
    logic [7:0] selected_byte, tx_byte;
    logic tx_valid, tx_busy;

    function automatic logic [15:0] crc_update(
        input logic [15:0] initial_crc, input logic [7:0] data
    );
        logic [15:0] crc;
        crc = initial_crc;
        for (int bit_index = 7; bit_index >= 0; bit_index--) begin
            if (crc[15] ^ data[bit_index])
                crc = {crc[14:0], 1'b0} ^ 16'h1021;
            else
                crc = {crc[14:0], 1'b0};
        end
        crc_update = crc;
    endfunction

    assign sample_ready = (state == IDLE) && !reset;
    assign gcm_start = (state == ENCRYPT_START);

    aes_gcm_128_ext #(.GHASH_DIGIT(GHASH_DIGIT)) encryption (
        .clk(clk), .reset(reset), .start(gcm_start), .decrypt_mode(1'b0),
        .key(key_q), .iv(iv_q), .aad_block(aad_q),
        .plaintext0(plaintext0_q), .plaintext1(plaintext1_q),
        .received_ciphertext0(128'd0), .received_ciphertext1(128'd0),
        .received_tag(128'd0), .data_out0(ciphertext0),
        .data_out1(ciphertext1), .tag(tag), .auth_ok(), .done(gcm_done)
    );

    uart_tx #(.CLK_FREQ(CLK_FREQ), .BAUD_RATE(BAUD_RATE)) serial_tx (
        .clk(clk), .reset(reset), .data_in(tx_byte), .data_valid(tx_valid),
        .tx(uart_tx_line), .busy(tx_busy)
    );

    always_comb begin
        if (byte_index == 7'd0)
            selected_byte = 8'hA5;
        else if (byte_index <= 7'd12)
            selected_byte = iv_q[95 - 8*(byte_index - 7'd1) -: 8];
        else if (byte_index <= 7'd28)
            selected_byte = aad_q[127 - 8*(byte_index - 7'd13) -: 8];
        else if (byte_index <= 7'd44)
            selected_byte = ciphertext0[127 - 8*(byte_index - 7'd29) -: 8];
        else if (byte_index <= 7'd60)
            selected_byte = ciphertext1[127 - 8*(byte_index - 7'd45) -: 8];
        else if (byte_index <= LAST_COVERED)
            selected_byte = tag[127 - 8*(byte_index - 7'd61) -: 8];
        else if (byte_index == 7'd77)
            selected_byte = tx_crc[15:8];
        else
            selected_byte = tx_crc[7:0];
    end

    always_ff @(posedge clk) begin
        if (sample_ready && sample_valid) begin
            key_q        <= key;
            iv_q         <= message_iv;
            aad_q        <= {8'd1, 8'd1, 16'd0, sensor_id, 64'd0};
            plaintext0_q <= {sequence_number, timestamp_ms, temperature_centi_c, 48'd0};
            plaintext1_q <= {64'd0, sensor_status, 48'd0};
        end

        if (state == ENCRYPT_WAIT && gcm_done)
            tx_crc <= 16'hFFFF;
        else if (state == TX_REQUEST && !tx_busy) begin
            tx_byte <= selected_byte;
            if (byte_index <= LAST_COVERED)
                tx_crc <= crc_update(tx_crc, selected_byte);
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            state       <= IDLE;
            byte_index  <= 0;
            tx_valid    <= 0;
            packet_done <= 0;
        end else begin
            tx_valid    <= 0;
            packet_done <= 0;

            case (state)
                IDLE: if (sample_valid)
                    state <= ENCRYPT_START;
                ENCRYPT_START:
                    state <= ENCRYPT_WAIT;
                ENCRYPT_WAIT: if (gcm_done) begin
                    byte_index <= 0;
                    state      <= TX_REQUEST;
                end
                TX_REQUEST: if (!tx_busy) begin
                    tx_valid <= 1;
                    state    <= TX_ACCEPT;
                end
                TX_ACCEPT: if (tx_busy)
                    state <= TX_COMPLETE;
                TX_COMPLETE: if (!tx_busy) begin
                    if (byte_index == LAST_BYTE) begin
                        packet_done <= 1;
                        state       <= IDLE;
                    end else begin
                        byte_index <= byte_index + 1'b1;
                        state      <= TX_REQUEST;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
