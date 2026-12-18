# Release notes

## 0.9.0

- Create Screen campaigns with product, automation, communication, random domain IDs and one follow-up per question.
- Upload temporary PNG, JPEG and GIF test logos alongside project archives.

## 0.7.2

- Restore the original variant-file initializer overload for callers that reference it as a function value.

## 0.7.1

- Preserve optional binary-file metadata in parent-question and variant responses.
- Reject binary response files in textual variant replacements and omit response-only binary markers from requests.

## 0.7.0

- Create project-template pads with starter-file overlays or a ZIP archive.
- Discover available environments and starter code with `listLanguages()` and `getLanguage(_:)`, preserving catalogue JSON.
- Recognize the current documented project identifiers.

## 0.6.2

- Let question-seeded pads inherit the question environment without a single-file language override.

## 0.6.1

- Retrieve Screen campaign definitions with ordered questions, settings, and team identity.

## 0.6.0

- **Breaking:** Full project variant languages and removed-file contents are optional.
  Callers must handle a null language and path-only removed files.

- Encode parent-question instruction and structured file arrays as JSON strings.

- Retain UUID Screen question results, candidate answers, evaluation breakdowns, timer settings, and report activity fields while preserving integer list summaries.

- Retain parent-question starter files and compact variant metadata, with hidden and template deletion options in structured requests.

- Expose Screen question usage, answer and test-case frequencies, and score distribution insights.

- Upload raw Screen project archives with exact byte headers, local size validation, and typed temporary file IDs.

- Retrieve Screen candidate AI Assist conversations with ordered messages and original structured output.

- Add the Screen question library with typed summaries, details, writable payloads, filtering, pagination, creation, and updates.

- Download candidate-modified Screen project archives as binary data with configured bounds and timeouts.

- Set question sharing and custom database identity in JSON and ZIP mutations, with author permission checks in the mock.

- Create Screen campaigns with ordered selected or random questions, typed settings, and matching demo routes.

- Retain optional Interview analytics, structured outlines, transcripts, and owner review reports through decoding and optimistic edits.

- Configure pad access lists, coaching, take-home timing, and AI Assist while preserving omitted defaults and explicit false values.

- Restore pad and question pagination identities after the transport protocol changed.
- Filter Interview questions and organization questions, with title and usage sorting and filters preserved during incremental loading.

- Add typed Interview `getUser()` and Screen `getMe()` account introspection with demo responses.

- Use `https://screen.coderpad.io` as the default US Screen API origin.
- Preserve optional instruction step names in question reads and writes.
- Add optional duplicate-invitation policy to Screen requests and demo behavior.

- Preserve literal plus signs in raw API query keys and values, including opaque cursors and question searches.

## 0.5.19

- Add question variant CRUD, typed JSON attributes with distinct omitted, blank, and default starter-code states, and matching demo routes.

- Require PaginatedRESTClient 0.5 and SafeURLKit 0.2, whose APIs CoderPadKit uses.

## 0.5.16

- Decode paged pad, question, and event responses element-by-element, so a record the per-record validation rejects is dropped from its page instead of failing it.
  0.5.14 added several checks that reject a whole `Pad` or `Question` (the ID format, the lifecycle ordering, and nonnegative counts).
  At the time, `PadsPage.pads` was a plain `[Pad]`.
  An invalid record caused the entire page to fail.
  The number dropped is logged.
  The validation is unchanged; it is no longer destructive.

## 0.5.15

- Report contradictory lifecycle timestamps instead of refusing to decode the record.
  0.5.14 made `Pad` throw a `DecodingError` when `updated_at` preceded `created_at`, when `ended_at` preceded `created_at`, or when `ended_at` was set on a pad whose state was started/active/running/pending/draft, and made `Question` throw on the same `updated_at` ordering.
  Ordinary clock skew between the two writes is enough to produce one.
  Those records decode again, and the contradictions are exposed as `Pad.lifecycleInconsistencies` / `Question.lifecycleInconsistencies` and the `lifecycleDiagnostic` sentence, matching how malformed sub-elements are already skipped, counted, and reported through `omitted*Diagnostic`.

## 0.5.14

- **Breaking, undocumented at the time:** `PadEvent` no longer conforms to `Identifiable` and its synthesized `id` (`"<instant>-<kind>-<user>-<message>"`) is gone.
  Callers that used it for view identity or feed signatures must derive their own.
- **Breaking:** the memberwise initializers of `Pad`, `ScreenCampaign`, `ScreenTestSession`, and `ScreenReport` now `throw`, validating ids, names, scores, and timestamps.
  Previews and fixtures that built these values need `try`.
- **Breaking:** `PadCreate.teamID` and `PadUpdate.teamID` must be a canonical UUID or the mutation is rejected before networking with `PadMutationValidationError.invalidTeamID`, matching the Interview API's documented `team_id` type.
- **Breaking:** `Pad.webURL` and `Pad.playbackURL` now go through `OpenableHTTPSURL`, which accepts `https` only, so a pad served over plain `http` yields `nil` and callers fall back to their own base URL.

- Encode pad ownership mutations as `user_email`, matching the Interview create/modify pad contract.
  `PadCreate` and `PadUpdate` previously sent the response-only `owner_email` field, so ownership changes could be ignored.
- Add typed structured-file support to question creation and updates.
  Pass `QuestionFileContent` values through `QuestionCreate.fileContents` or `QuestionUpdate.fileContents`; CoderPadKit sends them as `question[file_contents]` and rejects conflicting starter-content representations before networking.
- Add data-oriented ZIP uploads to question creation and updates.
  Pass a `QuestionZIPUpload(data:filename:)` as the `zipFile` argument to `createQuestion` or `updateQuestion`; CoderPadKit sends it as `question[zip_file]` using multipart form data and rejects any simultaneous starter-content representation before networking.
