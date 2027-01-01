OPENSCAD ?= openscad
BACKEND  ?= manifold
FORMAT   ?= stl
OUT      ?= out
PROFILE_DIR ?= profiles/orca
# プリンターに載せているフィラメント (profiles/orca/filaments/<FILAMENT>.json)
FILAMENT ?= matte_pla
PROFILES := $(PROFILE_DIR)/machine.json $(PROFILE_DIR)/process.json $(PROFILE_DIR)/filaments/$(FILAMENT).json
export PROFILE_DIR FILAMENT
ifeq ($(wildcard $(PROFILE_DIR)/filaments/$(FILAMENT).json),)
$(error フィラメントのプリセットがない: $(PROFILE_DIR)/filaments/$(FILAMENT).json)
endif

export OPENSCADPATH := $(CURDIR)/lib

# プロジェクト直下が出力対象。各プロジェクトの lib/ は含めない。
SRCS := $(wildcard models/*/*.scad)
MODEL_DIRS := $(sort $(dir $(SRCS)))
PROJECT_TARGETS := $(patsubst models/%/,project-%,$(MODEL_DIRS))
NAMES := $(basename $(notdir $(SRCS)))
ifneq ($(words $(NAMES)),$(words $(sort $(NAMES))))
$(error 出力名が重複しています: $(sort $(foreach n,$(NAMES),$(if $(word 2,$(filter $(n),$(NAMES))),$(n)))))
endif
vpath %.scad $(MODEL_DIRS)

outputs = $(addprefix $(OUT)/,$(addsuffix .$(FORMAT),$(basename $(notdir $(1)))))
SCAD_FLAGS := --backend=$(BACKEND)
PNG_FLAGS  := --autocenter --viewall --imgsize=1024,768 --colorscheme=Tomorrow

.PHONY: all png clean status FORCE
all: $(call outputs,$(SRCS))
png: $(addprefix $(OUT)/,$(addsuffix .png,$(NAMES)))

# make project-grid40 などでプロジェクト単位にビルド
.SECONDEXPANSION:
.PHONY: $(PROJECT_TARGETS)
$(PROJECT_TARGETS): project-%: $$(call outputs,$$(wildcard models/$$*/*.scad))

$(OUT)/%.stl: %.scad | $(OUT)
	$(OPENSCAD) $(SCAD_FLAGS) -d $@.d -o $@ $<

$(OUT)/%.3mf: %.scad | $(OUT)
	$(OPENSCAD) $(SCAD_FLAGS) -d $@.d -o $@ $<

$(OUT)/%.png: %.scad | $(OUT)
	$(OPENSCAD) $(SCAD_FLAGS) $(PNG_FLAGS) -d $@.d -o $@ $<

# スライス (profiles/orca のプリセットと FILAMENT のフィラメントを使用)
# out/foo@9.gcode のように @N を付けると foo を N 個並べてスライスする
# FILAMENT を切り替えたら作り直すよう、使ったフィラメント名を out/.filament に残す
FILAMENT_STAMP := $(OUT)/.filament
$(FILAMENT_STAMP): FORCE | $(OUT)
	@[ "$$(cat $@ 2>/dev/null)" = "$(FILAMENT)" ] || echo "$(FILAMENT)" > $@

# 底面開閉式は長辺 222.35 mm。自動ブリムがベッドからはみ出すため個別指定。
$(OUT)/tissue_box_flat_body.gcode $(OUT)/tissue_box_flat_lid.gcode \
$(OUT)/tissue_box_flat_body_reinforced.gcode $(OUT)/tissue_box_flat_lid_reinforced.gcode \
$(OUT)/tissue_box_flat_lid_strong.gcode $(OUT)/tissue_box_flat_pair.gcode: export NO_BRIM := 1

$(OUT)/%.gcode: $$(OUT)/$$(firstword $$(subst @, ,$$*)).stl $(PROFILES) $(FILAMENT_STAMP) tools/slice.sh
	COPIES=$(or $(word 2,$(subst @, ,$*)),1) tools/slice.sh $< $@

# プリンター操作: make print-<model> / make upload-<model> / make status
print-%: $(OUT)/%.gcode
	tools/moonraker.sh print $<

upload-%: $(OUT)/%.gcode
	tools/moonraker.sh upload $<

status:
	@tools/moonraker.sh status

$(OUT):
	mkdir -p $@

clean:
	rm -rf $(OUT)

# 中間生成物 (STL) を自動削除しない
.SECONDARY:

# 移動前のソースを指す古い依存ファイルは読み込まない。
-include $(foreach dep,$(wildcard $(OUT)/*.d),$(if $(filter $(SRCS),$(file <$(dep))),$(dep)))
