# Evidence behind the explain skill

Checked on 2026-12-30 against each study's abstract, or its full text where marked. An effect size (g or d) of 0.2 is small, 0.5 medium, 0.8
large.

**Limits of all of it.** No study has tested this skill. Most took place in schools and universities, many in mathematics and science, not
with working developers reading real code. An effect found there is a good reason to try a rule here, not a proof that it works here.

## Strong: meta-analyses

| Rule                                   | Study                                | Finding                                                                                                 |
| -------------------------------------- | ------------------------------------ | ------------------------------------------------------------------------------------------------------- |
| Fit the reader                         | [1] 60 experiments, 5,924 people     | Much help suits beginners (d = 0.505); little help suits experienced learners (d = -0.428)              |
| Follow one real value                  | [2] 55 studies, mathematics          | Worked examples help (g = 0.48); correct examples alone help most                                       |
| Correct the likely wrong idea openly   | [3] 44 comparisons, 3,869 people     | Text that names and refutes a wrong idea beats text that does not (g = 0.41)                            |
| Let the reader check                   | [4] 69 effect sizes                  | Prompting learners to explain to themselves helps (g = 0.55); see the conflict below                    |
| Leave out what does not help           | [5] review of Mayer's research       | Removing interesting but irrelevant detail (g = 1.00); coherent sentences (g = 0.63)                    |
| Diagrams beside text                   | [5]                                  | Several media beat one (g = 0.68); text with diagrams (g = 0.45)                                        |
| Draw the code as it is                 | [6] 12 experiments, Java code        | Design diagrams improved code comprehension; diagrams of the problem domain might reduce it and cost time |

## Moderate: one study, or no controlled comparison

| Rule                            | Study                                  | Finding                                                                                          |
| ------------------------------- | -------------------------------------- | ------------------------------------------------------------------------------------------------ |
| Cover three sides               | [7] the Block Model                    | A model that separates text, execution, and purpose. It organizes teaching; it is not a test of it |
| Purpose: say why                | [8] field study at Microsoft           | The intent behind existing code was among the hardest things for developers to find out          |
| Name each step by its purpose   | [9] 265 students, one semester         | Better quizzes and fewer failures or dropouts; exam scores no better                             |
| Ask for a prediction            | [10] PRIMM, 493 pupils aged 11-14      | Better post-test than the control group. Prediction is one of five parts, not tested alone       |
| Change the side when unclear    | [11] 971 students (full text read)     | Answers 7.7 points better with varied explanations, but not significant after correction (p = 0.095) |

## Why an explanation alone is not enough

- [12] reviews why instructional explanations often do not contribute to learning.
- [13] 21 experiments: explanations added to worked examples bring minimal benefit. They help more with concepts than with procedures, and are
  not necessarily better than learners explaining to themselves.
- [14] Pupils who practiced with plain GPT-4 did 48% better in practice and 17% worse on the exam without it. A version with safeguards
  removed most of the harm, but did not beat having no AI.

## Where the studies disagree

- **Questions and examples together.** [4] finds that self-explanation prompts help; [2] finds worked examples did worse with them than
  without. So the skill asks one optional question after the explanation, never inside the example.
- **Small steps.** One meta-analysis finds a small to medium benefit from splitting material into segments [15]; [5] finds none that is
  significant (g = 0.19). The skill therefore does not claim that shorter steps are better in themselves.

## No study found

Judgment, open to change when use shows otherwise: answer first, the example before the general rule, plain words, the analogy rule,
`file:line` references, the limit of about eight boxes, and the table that matches size to question.

From use: call things by their real name, and never translate technical terms. A reader who knew the terms found descriptions and translations
in their place harder to follow.

Reading the real code and changing nothing are safety rules, not teaching rules.

## Studies

1. A cornerstone of adaptivity: a meta-analysis of the expertise reversal effect. Learning and Instruction, 2025.
   https://doi.org/10.1016/j.learninstruc.2025.102142
2. Barbieri et al. A meta-analysis of the worked examples effect on mathematics performance. Educational Psychology Review, 2023.
   https://doi.org/10.1007/s10648-023-09745-1
3. Schroeder and Kucera. Refutation text facilitates learning. Educational Psychology Review, 2022.
   https://doi.org/10.1007/s10648-021-09656-z
4. Bisra et al. Inducing self-explanation: a meta-analysis. Educational Psychology Review, 2018.
   https://doi.org/10.1007/s10648-018-9434-x
5. A meta-analysis of Richard Mayer's multimedia learning research, 2025.
   https://www.sciencedirect.com/science/article/pii/S1747938X25000673
6. Do software models based on the UML aid in source-code comprehensibility? Aggregating evidence from 12 controlled experiments. Empirical
   Software Engineering, 2018. https://doi.org/10.1007/s10664-017-9591-4
7. Schulte. Block Model: an educational model of program comprehension as a tool for a scholarly approach to teaching. ICER 2008.
   https://doi.org/10.1145/1404520.1404535
8. Ko et al. Information needs in collocated software development teams. ICSE 2007.
   https://www.microsoft.com/en-us/research/wp-content/uploads/2016/02/icse07_ko.pdf
9. Reducing withdrawal and failure rates in introductory programming with subgoal labeled worked examples. International Journal of STEM
   Education, 2020. https://doi.org/10.1186/s40594-020-00222-7
10. Sentance et al. Teaching computer programming with PRIMM: a sociocultural perspective. Computer Science Education, 2019.
    https://doi.org/10.1080/08993408.2019.1608781
11. Bernstein et al. Exploring the value of diverse LLM explanations in introductory programming. SIGCSE Virtual 2026.
    https://arxiv.org/abs/2606.28882
12. Wittwer and Renkl. Why instructional explanations often do not work. Educational Psychologist, 2008.
    https://doi.org/10.1080/00461520701756420
13. Wittwer and Renkl. How effective are instructional explanations in example-based learning? Educational Psychology Review, 2010.
    https://doi.org/10.1007/s10648-010-9136-5
14. Bastani et al. Generative AI without guardrails can harm learning. PNAS, 2025. https://doi.org/10.1073/pnas.2422633122
15. A meta-analysis of the segmenting effect. Educational Psychology Review, 2019. https://doi.org/10.1007/s10648-018-9456-4
