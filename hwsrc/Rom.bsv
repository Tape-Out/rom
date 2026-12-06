package Rom;

import Vector::*;
import RegIf::*;
import RomImage::*;
import RomTable::*;

typedef struct {
  Bool zeroWait;
} RomCfg;

interface RomIfc#(numeric type aw, numeric type dw, numeric type words);
  interface RegTarget#(aw, dw) mem;
endinterface

module mkRomOfCfg#(Bool zeroWait, Vector#(words, Bit#(32)) tbl)(RegTarget#(aw, dw))
    provisos (Add#(0, dw, 32), Add#(_a, TLog#(words), aw));

  Reg#(Bool)        ans  <- mkReg(False);
  Reg#(RegRsp#(dw)) rspR <- mkReg(RegRsp { rdata: 0, err: False });

  Wire#(Bool)            takeV <- mkDWire(False);
  Wire#(RegReq#(aw, dw)) takeR <- mkDWire(unpack(0));

  Integer n = valueOf(words);

  rule step (!zeroWait);
    if (takeV) begin
      Bit#(aw) idx = takeR.addr >> 2;
      Bool oob = idx >= fromInteger(n);
      Bit#(TLog#(words)) i = truncate(idx);
      Bool bad = takeR.write || oob;
      rspR <= RegRsp { rdata: bad ? 0 : tbl[i], err: bad };
      ans  <= True;
    end else
      ans <= False;
  endrule

  Bit#(aw) zIdx = takeR.addr >> 2;
  Bool zOob = zIdx >= fromInteger(n);
  Bit#(TLog#(words)) zI = truncate(zIdx);
  Bool zBad = takeR.write || zOob;

  method Action req(Bool valid, RegReq#(aw, dw) r);
    if (zeroWait) begin
      takeV <= valid;
      takeR <= r;
    end else if (valid && !ans) begin
      takeV <= True;
      takeR <= r;
    end
  endmethod
  method Bool ready = zeroWait ? True : !ans;
  method Bool rspValid = zeroWait ? takeV : ans;
  method RegRsp#(dw) rsp = zeroWait ? RegRsp { rdata: zBad ? 0 : tbl[zI], err: zBad } : rspR;
endmodule

module mkRomOf#(Vector#(words, Bit#(32)) tbl)(RegTarget#(aw, dw))
    provisos (Add#(0, dw, 32), Add#(_a, TLog#(words), aw));
  RegTarget#(aw, dw) t <- mkRomOfCfg(False, tbl);
  return t;
endmodule

module mkRom#(RomCfg cfg)(RomIfc#(aw, dw, words))
    provisos (Add#(0, dw, 32), Add#(_a, TLog#(words), aw));
  Vector#(words, Bit#(32)) tbl = fill(image);
  RegTarget#(aw, dw) t <- mkRomOfCfg(cfg.zeroWait, tbl);
  interface mem = t;
endmodule

endpackage
