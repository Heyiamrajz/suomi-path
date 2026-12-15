import com.heyiamrajz.suomiopettaja.StudyRules;
public class StudyRulesTest {
  public static void main(String[] args) {
    check(StudyRules.correct("  HYVÄÄ   HUOMENTA! ", "Hyvää huomenta."),"case and spaces");
    check(!StudyRules.correct("hyvaa","hyvää"),"preserve accents");
    check(StudyRules.correct("a\u0308","ä"),"canonical unicode");
    check(StudyRules.xpGain(6,5,8)==0,"lower score");
    check(StudyRules.xpGain(6,6,8)==0,"equal score");
    check(StudyRules.xpGain(6,8,8)==20,"higher score");
    check(StudyRules.passed(6,8)&&!StudyRules.passed(5,8),"pass threshold");
    check(StudyRules.nextInterval(1,true)==2&&StudyRules.nextInterval(30,true)==30&&StudyRules.nextInterval(9,false)==0,"spaced review");
    System.out.println("PASS: Finnish answer checks, XP, passing and spaced review");
  }
  static void check(boolean yes,String name){if(!yes) throw new AssertionError(name);}
}
