---
name: new-migration
description: Scaffold a new database migration file named the way the project names them, and remind the user how to apply it locally and remotely, using the Migrations section of CLAUDE.md
disable-model-invocation: true
---

Create a new database migration file for this project.

Read the **Migrations** section of CLAUDE.md first. It names the migrations directory, the
filename pattern, the header comment, the apply commands and sometimes a `Create with` command.
If the section is missing or still holds `<!-- FILL IN -->` placeholders, stop and ask the user
for the directory and the apply commands. Do not guess them.

## The `Create with` command

A line with no command in it counts as no line. Without one, write the file by hand (Steps, below),
unless a tool plainly made the existing migrations: then stop, and ask the user for the tool's
command.

With one, the migration tool names and writes the file itself. Run the command instead of steps 1 to
4, and do not rename the file. Fill in `{description}` with a snake_case summary of the invocation
argument: one word of lowercase letters, digits and underscores, never the argument as typed. **Do not
run it if it would change a database in any way,** by applying this migration or an earlier one that
is still pending, or by resetting anything, or if you cannot tell. Say so and ask.

If the command makes no file (some tools write nothing until the schema has changed), show its output
and stop. Never write the file by hand then: the tool may skip a file it did not make.

## Steps

1. Take the filename pattern from CLAUDE.md. The default is
   `YYYYMMDD{sequence}_{description}.sql`, with the sequence zero-padded to 6 digits
   (`000001`, `000002`, …). If existing migrations clearly follow another pattern, say so and
   ask which one to use.
2. Fill in the pattern's date, if it has one, from `date`. For its number, list the migrations in
   the directory and its subfolders, take those with the same date (all of them, when the pattern
   has no date), and add 1 to the highest number. Compare as numbers, so 10 comes after 9, and
   keep the zero-padding. With none, start at 1.
3. Build the filename, with `{description}` a snake_case summary of the invocation argument.
4. Create the file with a header comment and a placeholder body:

   ```sql
   -- Migration: {description}
   -- Created: {YYYY-MM-DD}

   -- Add your SQL here
   ```

5. Print the full path of the created file.
6. Remind the user of the apply commands from CLAUDE.md: the local one first, then the remote
   one. If CLAUDE.md marks a command as one that reaches a remote database, repeat that warning
   in bold.
