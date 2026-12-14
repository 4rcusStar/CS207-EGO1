// Cell 0 occupies bits 35:32. Zero represents the hole.
module game(input clk, reset, confirm, view_key, undo_key, step_key, mode_key,
            input [3:0] number, input blink,
            output [15:0] led, output [31:0] digits);
    localparam ENTRY=0, PLAY=1, WON=2, SCORE=3;
    localparam GOAL=36'h123456780, START=36'h123456708;
    reg [1:0] state;
    reg [35:0] board, saved;
    reg [3:0] count;
    reg [8:0] used;
    reg [6:0] good, bad, old_good, old_bad;
    reg demo, hints, error, old_error, can_undo;
    reg [2:0] stage;
    wire [3:0] tile = demo ? (stage==1 ? 4'd1 : 4'd8) : number;

    // Explicit neighbor masks avoid wraparound between rows.
    function [8:0] neighbors(input [3:0] pos);
        case(pos)
            0: neighbors=9'b000001010;
            1: neighbors=9'b000010101;
            2: neighbors=9'b000100010;
            3: neighbors=9'b001010001;
            4: neighbors=9'b010101010;
            5: neighbors=9'b100010100;
            6: neighbors=9'b010001000;
            7: neighbors=9'b101010000;
            default: neighbors=9'b010100000;
        endcase
    endfunction
    reg [8:0] adjacent;
    reg [7:0] mask;
    reg [35:0] moved;
    integer i;
    reg [3:0] value;
    always @* begin
        adjacent=0;
        for(i=0;i<9;i=i+1)
            if(board[35-i*4 -:4]==0) adjacent=neighbors(i);
        mask=0;
        moved=board;
        for(i=0;i<9;i=i+1) begin
            value=board[35-i*4 -:4];
            if(adjacent[i] && value!=0) mask=mask | (8'h80 >> (value-1'b1));
            if(value==0) moved[35-i*4 -:4]=tile;
            else if(value==tile) moved[35-i*4 -:4]=0;
        end
    end
    wire legal = tile>=1 && tile<=8 && |(mask & (8'h80 >> (tile-1'b1)));
    wire [35:0] entered = board | ({32'b0,number} << ((8-count)*4));
    wire advance = demo ? step_key : confirm;
    always @(posedge clk) begin
        if(reset || mode_key || (demo && step_key && stage==4)) begin
            demo <= reset ? 0 : (demo ^ mode_key);
            stage<=0;
            state<=ENTRY;
            count<=0;
            used<=0;
            board<=0;
            good<=0;
            bad<=0;
            error<=0;
            hints<=0;
            can_undo<=0;
        end else begin
            if(view_key) hints<=~hints;
            if(!demo && undo_key && can_undo && (state==PLAY || state==WON)) begin
                board<=saved;
                good<=old_good;
                bad<=old_bad;
                error<=old_error;
                can_undo<=0;
                state<=PLAY;
            end else if(advance) begin
                if(demo) begin
                    stage<=stage+1'b1;
                    hints<=stage!=3;
                end
                case(state)
                    ENTRY: if(demo) begin
                        board<=START;
                        state<=PLAY;
                    end else if(number>8 || used[number]) error<=1;
                    else begin
                        board<=entered;
                        used[number]<=1;
                        count<=count+1'b1;
                        error<=0;
                        if(count==8) state<=entered==GOAL ? WON : PLAY;
                    end
                    PLAY: begin
                        saved<=board;
                        old_good<=good;
                        old_bad<=bad;
                        old_error<=error;
                        can_undo<=1;
                        error<=!legal;
                        if(legal) begin
                            board<=moved;
                            if(good<99) good<=good+1'b1;
                            if(moved==GOAL) state<=WON;
                        end else if(bad<99) bad<=bad+1'b1;
                    end
                    WON: begin state<=SCORE; hints<=0; end
                    SCORE: hints<=0;
                endcase
            end
        end
    end

    // F blanks a digit, E marks a rejected entry.
    reg [35:0] face;
    integer j;
    always @* begin
        face=board;
        for(j=0;j<8;j=j+1)
            if(board[35-4*j -:4]==0) face[35-4*j -:4]=4'hf;
        if(state==ENTRY && error) face[35-count*4 -:4]=count==8 ? 4'hf : 4'he;
    end
    function [7:0] decimal_pair(input [6:0] n);
        begin
            decimal_pair[7:4]=n/10;
            decimal_pair[3:0]=n%10;
        end
    endfunction
    assign digits=state==SCORE ? {decimal_pair(good),16'hffff,decimal_pair(bad)} : face[35:4];
    wire [7:0] info=hints ? mask : {good[3:0],bad[3:0]};
    wire status=state==WON || state==SCORE || (error && blink);
    wire active=!(demo && stage==0) && !reset;
    assign led=active ? {state==ENTRY ? 8'b0 : info,face[3:0],1'b0,!demo,demo,status} : 0;
endmodule
