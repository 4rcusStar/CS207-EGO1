module top #(parameter FILTER=1000000, SCAN=14, FLASH=24)(
    input clk, rst_n, input [4:0] key, input [3:0] sw,
    output [15:0] led, output [7:0] an, left_seg, right_seg);
    (* ASYNC_REG="TRUE" *) reg [1:0] startup=3;
    always @(posedge clk or negedge rst_n)
        if(!rst_n) startup<=3;
        else startup<={startup[0],1'b0};
    wire reset=startup[1];
    (* ASYNC_REG="TRUE" *) reg [8:0] meta, sync_io;
    always @(posedge clk) begin
        meta<={key,sw};
        sync_io<=meta;
    end
    wire [4:0] press;
    genvar k;
    generate for(k=0;k<5;k=k+1) begin: buttons
        reg stable, pulse;
        reg [$clog2(FILTER)-1:0] timer;
        always @(posedge clk) begin
            pulse<=0;
            if(reset) begin
                stable<=0;
                timer<=0;
            end else if(stable==sync_io[k+4]) timer<=0;
            else if(timer==FILTER-1) begin
                stable<=sync_io[k+4];
                pulse<=sync_io[k+4];
                timer<=0;
            end else timer<=timer+1'b1;
        end
        assign press[k]=pulse;
    end endgenerate

    reg [25:0] ticks;
    always @(posedge clk)
        if(reset) ticks<=0;
        else ticks<=ticks+1'b1;
    wire [31:0] digits;
    game core(clk,reset,press[0],press[1],press[2],press[3],press[4],
              sync_io[3:0],ticks[FLASH],led,digits);

    function [7:0] encode(input [3:0] n);
        case(n)
            0: encode=8'hfc;
            1: encode=8'h60;
            2: encode=8'hda;
            3: encode=8'hf2;
            4: encode=8'h66;
            5: encode=8'hb6;
            6: encode=8'hbe;
            7: encode=8'he0;
            8: encode=8'hfe;
            9: encode=8'hf6;
            14: encode=8'h9e;
            default: encode=0;
        endcase
    endfunction
    wire [1:0] index=ticks[SCAN +:2];
    wire [3:0] select_digit=(reset || ticks[SCAN-1:0]==0) ? 0 : (4'b1000 >> index);
    assign an={select_digit,select_digit};
    assign left_seg=encode(digits[31-index*4 -:4]);
    assign right_seg=encode(digits[15-index*4 -:4]);
endmodule
