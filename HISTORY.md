# History

## 2.0.0 / Unreleased

* Require Ruby 4.0+ (backwards incompatible); only test on latest Ruby
* Add `ostruct` as a runtime dependency (no longer a default gem in Ruby 4.0)
* Upgrade development dependencies to rake 13.4 and rspec 3.13
* Replace Travis with GitHub Actions
* Commit Gemfile.lock
* Target LilyPond 2.26.0: `\\override Rest.direction = #UP/#DOWN` and `\\set Timing.beatStructure = 3,2,2` (re-emitted after a time signature change)

## 1.0.0 / 18 December 2011

* Use 1.9 stabby syntax for lambas rather than L alias (backwards incompatible)

## 0.0.1 / 10 December 2011

* Initial release
