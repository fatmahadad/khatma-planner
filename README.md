# Khatma — ختمة

A planner for reading the whole Quran over a set number of days, that tells you honestly whether you are ahead or behind.

## What it does

- Set how many pages you are reading (604 for a full mushaf by default), a start date and an end date.
- The plan works out the daily target and shows your progress: pages read, pages left, days left.
- Log what you read each day, in one number, and it adds it to that day.
- Every time you open it, it says where you stand: ahead, on track, behind, or past the date. When you are behind it tells you how many pages you are behind and how many pages a day it takes from here to still land on time.
- The plan and the daily log are saved on the device with `shared_preferences`, so they survive a reload.

## Built with

Flutter and Dart. The planning rules live in `lib/logic/khatma.dart` so they can be tested without the UI: the days in the plan, the daily target, the pages read and left, days left, pages needed a day from today, the gap to catch up, the status, and the day-by-day log.

```
lib/main.dart                  the app and the right-to-left wrapper
lib/logic/khatma.dart          the plan, the log, the status rules
lib/screens/home_screen.dart   the new-plan form and the dashboard
test/khatma_test.dart          tests for the planning rules
```

## Running it

```
flutter test
flutter run -d chrome
```
