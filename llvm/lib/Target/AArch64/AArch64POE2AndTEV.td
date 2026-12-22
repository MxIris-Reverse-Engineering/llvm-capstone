// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// The TIndex instructions of FEAT_S1POE2 and FEAT_TEV, backported from
// llvm-project 2d517861f404. LLVM 22 was the first release with them.
//
// Remove this file, and the TIndex table of AArch64SystemOperands.td, with the
// update to LLVM 22 or later: its own definitions replace them.

def FeatureS1POE2 : SubtargetFeature<"poe2", "HasS1POE2", "true",
  "Enable Stage 1 Permission Overlays Extension 2 instructions (FEAT_S1POE2)">;

def HasS1POE2 : Predicate<"Subtarget->hasS1POE2()">,
                AssemblerPredicateWithAll<(all_of FeatureS1POE2), "poe2">;

def FeatureTEV : SubtargetFeature<"tev", "HasTEV", "true",
  "Enable TIndex Exception-like Vector instructions (FEAT_TEV)">;

def HasTEV : Predicate<"Subtarget->hasTEV()">,
             AssemblerPredicateWithAll<(all_of FeatureTEV), "tev">;

def TIndexHintOperand : AsmOperandClass {
  let Name = "TIndexHint";
  let ParserMethod = "tryParseTIndexHint";
}

def TIndexhint_op : Operand<i32> {
  let ParserMatchClass = TIndexHintOperand;
  let PrintMethod = "printTIndexHintOp";
  let MCOperandPredicate = [{
    if (!MCOp.isImm())
      return false;
    return AArch64TIndexHint::lookupTIndexByEncoding(MCOp.getImm()) != nullptr;
  }];
}

//===----------------------------------------------------------------------===//
// Permission Overlays Extension 2 (FEAT_S1POE2)
//===----------------------------------------------------------------------===//

class TCHANGERegInst<string asm, bit isB> : I<
    (outs GPR64:$Xd),
    (ins GPR64:$Xn, TIndexhint_op:$nb),
    asm, "\t$Xd, $Xn, $nb", "", []>, Sched<[]> {
  bits<5> Xd;
  bits<5> Xn;
  bits<1> nb;
  let Inst{31-19} = 0b1101010110000;
  let Inst{18}    = isB;
  let Inst{17}    = nb;
  let Inst{16-10} = 0b0000000;
  let Inst{9-5}   = Xn;
  let Inst{4-0}   = Xd;
}

class TCHANGEImmInst<string asm, bit isB> : I<
    (outs GPR64:$Xd),
    (ins imm0_127:$imm, TIndexhint_op:$nb),
    asm, "\t$Xd, $imm, $nb", "", []>, Sched<[]> {
  bits<5> Xd;
  bits<7> imm;
  bits<1> nb;
  let Inst{31-19} = 0b1101010110010;
  let Inst{18}    = isB;
  let Inst{17}    = nb;
  let Inst{16-12} = 0b00000;
  let Unpredictable{16-12} = 0b11111;
  let Inst{11-5}  = imm;
  let Inst{4-0}   = Xd;
}

multiclass TCHANGEReg<string asm , bit isB> {
  def NAME : TCHANGERegInst<asm, isB>;
  def      : InstAlias<asm # "\t$Xd, $Xn",
                      (!cast<Instruction>(NAME) GPR64:$Xd, GPR64:$Xn, 0), 1>;
}

multiclass TCHANGEImm<string asm, bit isB> {
  def NAME : TCHANGEImmInst<asm, isB>;
  def      : InstAlias<asm # "\t$Xd, $imm",
                      (!cast<Instruction>(NAME) GPR64:$Xd, imm0_127:$imm, 0), 1>;
}

let Predicates = [HasS1POE2] in {
  defm TCHANGEBrr : TCHANGEReg<"tchangeb", true>;
  defm TCHANGEFrr : TCHANGEReg<"tchangef", false>;
  defm TCHANGEBri : TCHANGEImm<"tchangeb", true>;
  defm TCHANGEFri : TCHANGEImm<"tchangef", false>;
}

//===----------------------------------------------------------------------===//
// TIndex Exception-like Vector (FEAT_TEV)
//===----------------------------------------------------------------------===//

class TENTERInst<string asm> : I<
    (outs),
    (ins imm0_127:$imm, TIndexhint_op:$nb),
    asm, "\t$imm, $nb", "", []>, Sched<[]> {
  bits<7> imm;
  bits<1> nb;
  let Inst{31-18} = 0b11010100111000;
  let Inst{17}    = nb;
  let Inst{16-12} = 0b00000;
  let Unpredictable{16-12} = 0b11111;
  let Inst{11-5}  = imm;
  let Inst{4-0}   = 0b00000;
}

class TEXITInst<string asm> : I<
    (outs),
    (ins TIndexhint_op:$nb),
    asm, "\t$nb", "", []>, Sched<[]> {
  bits<1> nb;
  let Inst{31-11} = 0b110101101111111100000;
  let Inst{10}    = nb;
  let Inst{9-0}   = 0b1111100000;
}

multiclass TENTER<string asm> {
  def NAME : TENTERInst<asm>;
  def      : InstAlias<asm # "\t$imm",
                      (!cast<Instruction>(NAME) imm0_127:$imm, 0), 1>;
}

multiclass TEXIT<string asm> {
  def NAME : TEXITInst<asm>;
  def      : InstAlias<asm, (!cast<Instruction>(NAME) 0), 1>;
}

let Predicates = [HasTEV] in {
  defm TENTER : TENTER<"tenter">;
  defm TEXIT : TEXIT<"texit">;
}
