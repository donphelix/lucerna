# Changelog

All notable changes to Lucerna are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- A Lucerna icon: a lamp flame lighting an open book. On Android it follows the launcher's shape and themed icons, and reminders show their own small icon in the status bar.
- Wide windows and tablets: the Library, Routine and Settings tabs move to the side, and their content stays in the middle at a comfortable width instead of stretching. Routine shows today beside your last seven days.
- Reader: in a wide window or on a tablet, EPUB and Word text stays in a centred column of about 70 characters a line, instead of filling the window. Bigger text gets a wider column.
- Reader: when scrolling with a mouse or trackpad, scrolling again at the end of a chapter opens the next one, and at the start the previous one.
- Library: import EPUB files from the device, with covers, titles and authors. A book is never added twice: the same file, or another edition with the same title and author, opens the copy already in the library where you left off. A newly added book opens straight away. A damaged file is rejected without leaving files behind.
- Library: books are sorted with the most recently read first and show how far you have read.
- Library: import Word documents (.docx). Each Heading 1 becomes a chapter in the contents (or the Title style, then Heading 2; a document without headings is split about every 3,000 words). Bold, italic, underline, lists, tables, images, links and footnotes are kept, and an image at the very start becomes the cover. Word documents read like EPUB books, with the same themes, fonts, text size, page numbers and time left. The old .doc format is not supported; opening one explains how to save it as .docx or PDF.
- Library: import PDF files. The PDF is kept as it is, with the first page as its cover, the title and author from the file and its bookmarks as the contents. Read one page at a time with taps or swipes, or scroll through it; pinch to zoom, or set a zoom for each book in Display. Evening, Night and Midnight tint the page to match the theme. Pages read, time spent, pace and time left count as for any book. A scanned PDF opens and counts reading time, but its pages have no word counts. Adds about 7 MB to the app on a phone for the PDF engine (PDFium).
- Reader: read EPUB books page by page, with tap zones, swipes and arrow keys, moving across chapter boundaries.
- Reader: table of contents to jump to any chapter, with the chapter you are reading highlighted.
- Reader: Day, Evening, Night and Midnight themes designed to be easy on the eyes. By default the theme follows the time of day (Day from 7:00, Evening from 18:00, Night from 21:00), even while you read; choosing a theme keeps it fixed.
- Reader: adjustable text size, remembered between books.
- Reader: reopening a book returns to exactly where you left off, in both page and scroll mode, even if the app is closed straight after reading.
- Reader: choose the font: Serif, Sans or the book's original fonts. Serif is the default, so books stay readable on phones with an unusual system font.
- Reader: choose between turning pages and scrolling through each chapter.
- Reader: a footer shows the page within the chapter and how far you are through the book.
- Reader: larger text, clearer headings, a little space between paragraphs and adjustable line spacing (compact, comfortable or spacious), and the page colour fills the screen behind the system bars.
- Reader: the menu shows the current chapter's name and has buttons for the previous and next chapter. It appears by itself at the end of a chapter and hides again when you move on.
- Settings: a Settings tab to choose the default theme, font, line spacing, page turning and text size for books, with a button to restore the defaults.
- Settings: choose when the Automatic theme switches to Day, Evening and Night, to the minute, so it can follow your own sunrise and sunset. The defaults stay 7:00, 18:00 and 21:00, with a button to restore them, and the theme hint in Settings and the reader's Display sheet shows your times.
- Settings: back up the whole library (books, reading progress, routine, settings and reward song) to one file, and restore it on another phone or in another copy of Lucerna. Restoring asks first, then closes the app; the restored library is in place when you open it again. If the restored library cannot be opened, the old one is put back.
- Reader: display settings are kept per book. Changing them in a book's Display sheet affects only that book; Restore defaults there brings back the Settings tab's defaults, and the book follows them again.
- Routine: only real reading counts. Time on a page counts once you move forward from it, up to three minutes a page, and only if you stayed long enough to read its words at 600 words a minute or slower (flipping or fast scrolling through pages counts nothing); going back, jumping through the contents, leaving a book open without turning pages and time with the app in the background count nothing. Reading across midnight is split between the two days.
- Routine: daily reading goal (1 hour by default; 30 minutes to 4 hours), today's progress ring, reading streak and the last seven days of reading, all shown in hours and minutes, plus how far further through your book you got today.
- Routine: today's numbers refresh when you come back to the app, so they roll over to a new day.
- EPUB books whose `mimetype` entry is not the first file in the archive are accepted.
- Library: open EPUB, PDF and Word (.docx) files with Lucerna from Google Drive, the Files app or the share menu. The book is added to the library (or found there already) and opens straight away.
- Library: each book shows how much of it was read at a reading pace. A book counts as finished only when you reach the end with at least 90% of it read; otherwise Lucerna says how much was skipped. Reading done before this version counts as read.
- Library: one book at a time. The book you are reading is shown at the top under "Currently reading" with a Continue button. Opening another unfinished book asks "Finish it first?": keep reading, or switch books, which sets the current one aside until you open it again.
- Library and reader: time left in the book you are reading, measured from your own pace over your last 10 hours of reading, with how many days it takes at your daily goal ("About 4 h 30 min left · 2 days at your goal"). Shown on the Currently reading card and in the reader menu.
- Settings: a daily reminder at a time you choose (19:00 by default), off until you turn it on. It says how much is left of today's goal and offers to continue the book you are reading; tapping it opens the book. It does not come on days the goal is already reached, and Android may deliver it a little late to save battery. Notification permission is asked only when you turn it on.
- Reminders: start in the morning (7:00 by default) with a quote about reading, and another quote halfway to the main reminder. The quotes come from classic books and name the author and the book. They stop for the day once the goal is reached, come less often if you stop reading, and can be turned off in Settings.
- Reminders: a second reminder 3 hours after the first (by 22:30 at the latest) when the goal is still not reached, warning when your streak would end at midnight; it can be turned off in Settings. The wording changes from day to day and mentions your book and how far through it you are. After a day without reading the reminder offers a fresh start; if you stop reading, reminders come once a day after the third day, every other day after a week, and pause after two weeks until you open Lucerna again. Reminders now pop up at the top of the screen and show their full text.
- Reader: a "Goal reached" card appears at the page turn that reaches today's goal, with today's reading time, how much further you got and your streak.
- Settings: choose a reward song from your phone. When you reach your goal, the card offers Play my song; it never plays by itself, and stops when you tap Stop, close the book or leave the app.
- Routine: streak milestones at 3, 7, 30, 100 and 365 days, celebrated once and kept in a list.
- Library: finishing a book shows a card with your reading time, how many days it took and the date.
- Library: each book, including the one under "Currently reading", has a ⋮ menu button (long-press works too) to add it to your favourites (shown with a heart), mark it finished or not finished, set it aside, or remove it. Marking a book finished by hand shows the same summary as finishing it by reading. When you reach the end of a book that was partly skipped, the message offers Mark finished. Shelves: All, Reading, Favourites and Finished.
- Library: a book read through (at least 90% read when you reach the end) is marked finished and moves to the Finished shelf, and stays finished if you read it again. The Routine tab counts the books finished this year.
- Library: books whose cover is an SVG picture (such as Standard Ebooks' advanced editions) now show their cover.

[Unreleased]: https://github.com/donphelix/lucerna/commits/main
