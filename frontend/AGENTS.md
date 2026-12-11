# Frontend

Next.js 16 (App Router), React 19, TypeScript, Tailwind CSS 4. Drag and drop via @dnd-kit. Currently a frontend-only demo: board state lives in React state and resets on reload.

## Structure

- `src/app/layout.tsx` - root layout, loads Space Grotesk (display) and Manrope (body) fonts via `next/font/google`
- `src/app/page.tsx` - renders `KanbanBoard` at `/`
- `src/app/globals.css` - Tailwind import and color CSS variables (`--accent-yellow`, `--primary-blue`, `--secondary-purple`, `--navy-dark`, `--gray-text`, plus surface/stroke/shadow)
- `src/lib/kanban.ts` - types (`Card`, `Column`, `BoardData`), `initialData` (5 columns, 8 cards), `moveCard` (pure reorder/move logic), `createId`
- `src/components/KanbanBoard.tsx` - client component owning board state; handles drag start/end, column rename, add card, delete card
- `src/components/KanbanColumn.tsx` - droppable column with editable title input, sortable card list, `NewCardForm`
- `src/components/KanbanCard.tsx` - sortable card showing title/details with a Remove button
- `src/components/KanbanCardPreview.tsx` - card rendering used in the drag overlay
- `src/components/NewCardForm.tsx` - toggleable add-card form (title required, details optional)

## Data shape

```ts
BoardData = { columns: { id, title, cardIds[] }[], cards: Record<id, { id, title, details }> }
```

Column order is the array order; card order is each column's `cardIds` order.

## Not yet implemented

- Editing an existing card's title/details
- Persistence, backend calls, sign in, AI chat

## Tests

- Unit (Vitest + Testing Library, jsdom): `src/lib/kanban.test.ts`, `src/components/KanbanBoard.test.tsx`. Run `npm run test:unit`.
- E2E (Playwright, Chromium): `tests/kanban.spec.ts`, runs against `next dev` on port 3000. Run `npm run test:e2e`.

Test IDs: columns `column-<columnId>`, cards `card-<cardId>`. Column title input has aria-label "Column title".
