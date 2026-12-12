The compiled copy of Platform comes from platform.alt.ml, not platform.ml.

  $ mkdir generated
  $ echo 'let selected = 1' > platform.ml
  $ echo 'let selected = "alt"' > platform.alt.ml
  $ (echo '# 1 "platform.alt.ml"'; cat platform.alt.ml) > generated/platform.ml
  $ $OCAMLC -bin-annot -c generated/platform.ml
  $ cat > .merlin <<EOF
  > B generated
  > S .
  > SUFFIX .alt.ml .alt.mli
  > EOF
  $ echo 'let v = Platform.selected' > main.ml

Locating the value follows the line directive.

  $ $MERLIN single locate -look-for ml -position 1:20 -filename main.ml < main.ml | jq '.value.file'
  "$TESTCASE_ROOT/platform.alt.ml"

Locating the compilation unit follows the same line directive.

  $ $MERLIN single locate -look-for ml -position 1:11 -filename main.ml < main.ml | jq '.value.file'
  "$TESTCASE_ROOT/platform.alt.ml"

A preprocessor can insert bindings before the copy's first line directive.

  $ (echo 'let generated = 0'; cat generated/platform.ml) > generated/platform.pp.ml
  $ $OCAMLC -bin-annot -c -o generated/platform.cmo generated/platform.pp.ml
  $ $MERLIN single locate -look-for ml -position 1:11 -filename main.ml < main.ml | jq '.value.file'
  "$TESTCASE_ROOT/platform.alt.ml"

When the copy combines multiple sources, keep the compilation unit's filename.

  $ echo '# 1 "platform.ml"' >> generated/platform.ml
  $ echo 'let other = 1' >> generated/platform.ml
  $ $OCAMLC -bin-annot -c generated/platform.ml
  $ $MERLIN single locate -look-for ml -position 1:11 -filename main.ml < main.ml | jq '.value.file'
  "$TESTCASE_ROOT/platform.ml"

A generated prologue must not disambiguate two authored sources.

  $ (echo 'let generated = 0'; cat generated/platform.ml) > generated/platform.pp.ml
  $ $OCAMLC -bin-annot -c -o generated/platform.cmo generated/platform.pp.ml
  $ $MERLIN single locate -look-for ml -position 1:11 -filename main.ml < main.ml | jq '.value | startswith("Several source files")'
  true

Locations in another module should not redirect the compilation unit either.

  $ echo 'let selected = 2' > other.ml
  $ (echo '# 1 "other.ml"'; cat other.ml) > generated/platform.ml
  $ $OCAMLC -bin-annot -c generated/platform.ml
  $ $MERLIN single locate -look-for ml -position 1:11 -filename main.ml < main.ml | jq '.value.file'
  "$TESTCASE_ROOT/platform.ml"

The same lookup applies to a copied interface.

  $ echo 'val selected : int' > platform.mli
  $ echo 'val selected : string' > platform.alt.mli
  $ (echo '# 1 "platform.alt.mli"'; cat platform.alt.mli) > generated/platform.mli
  $ $OCAMLC -bin-annot -c generated/platform.mli
  $ $MERLIN single locate -look-for mli -position 1:11 -filename main.ml < main.ml | jq '.value.file'
  "$TESTCASE_ROOT/platform.alt.mli"
