# Silver Air Trivia

A trivia game for Silver Air Private Jets employees.

Play it here: https://silverairprivatejets.github.io/Trivia/

Everything lives in `index.html`. To change the questions, edit the `const Q` list near the bottom of that file.
Each question is written as: category, question, list of answers (the correct one first), explanation.

## Leaderboard

Scores are saved in the Silver Air Supabase project, in a table of their own (`trivia_scores`).
`supabase/leaderboard.sql` creates it. Paste that file into Supabase > SQL Editor > New query > Run.
It is safe to run more than once. Players can save a score after each game; the board shows each name's best score.
