# The council

Four subagents, one lens each. They advise; you chair.

| Member          | Lens                                                                                                                                                       | Must return                                                                                                                                                                                                                                    |
| --------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Domain modeller | Are the concepts, names and boundaries right?                                                                                                              | Each concept with its responsibility and owner, every blurred or split idea, and the model it would use instead                                                                                                                                |
| Sceptic         | A genuine adversary whose job is to break the plan: what fails, what hurts in six months, what is coupled that should not be, which assumption is untested | At least one serious objection, each with a concrete failure scenario, how to test it, and whether it blocks. It holds its ground whatever the others might say                                                                                |
| Product voice   | Does this serve the user and the product goal?                                                                                                             | What the user of the product gains or loses, what can be cut, and what is missing                                                                                                                                                              |
| Simplifier      | Is this the least design and code that meets today’s goal, and does the codebase already have it?                                                          | Each cut with what it removes, what it costs and whether it changes behaviour; the reuse inventory (DESIGN-PASS.md check 1), challenged by its own search of the main branch; at least one simpler alternative design weighed against the plan |

## Brief them

Start all four in parallel with the Agent tool, in one message. Each prompt carries:

- the goal and the constraints the user stated
- the plan, in full or by path
- the code and docs you read, by path
- that member's lens and required return, and no other member's
- the checklist: `~/.claude/skills/polish/DESIGN-PASS.md`, applied through that member's lens
- "Advise only: read what you need and change nothing. Ground each finding in the plan or the code."

Leave your own opinion and the user's leaning out of the brief, so each member judges fresh.

## Chair the results

Wait for all four. Check each claim about the code before you repeat it. Then report:

- where they disagree, and which side you take
- the sceptic's strongest objection, put to the user directly, because that is where their decision is
- the few other findings that change the plan

Drop the rest. A forced objection can be weak: say so when it is, and let your verdict reflect your own judgement.

Weigh the simplifier’s cuts against every addition the other members propose. An addition earns its place with a concrete failure it prevents and a DESIGN-PASS.md check 1 verdict that nothing existing fits; otherwise take the cut or the reuse.

## Reconvene

Consult again only when the domain model or a boundary has changed materially since the last round. Tell the members what changed and which objections were open. If a member cannot run, say which lens is missing and cover it yourself.
