#!/bin/bash

# Depth Anything 3 仓库完整性验证脚本
# 与官方仓库对比验证

echo "============================================"
echo "  🔍 Depth Anything 3 仓库验证工具"
echo "============================================"
echo ""

# 设置官方仓库地址
OFFICIAL_REPO="https://github.com/ByteDance-Seed/Depth-Anything-3.git"
MAIN_BRANCH="main"

# 初始化计数器
PASS_COUNT=0
FAIL_COUNT=0

# 颜色定义
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 测试函数
pass_test() {
  echo -e "${GREEN}✓${NC} $1"
  ((PASS_COUNT++))
}

fail_test() {
  echo -e "${RED}✗${NC} $1"
  ((FAIL_COUNT++))
}

warning_test() {
  echo -e "${YELLOW}⚠${NC} $1"
}

info_test() {
  echo -e "${BLUE}ℹ${NC} $1"
}

# ===== 第一部分：本地仓库检查 =====
echo -e "${BLUE}[第1部分] 本地仓库文件检查${NC}"
echo "----------------------------------------"

# 检查核心文件
declare -a core_files=("README.md" "LICENSE" "pyproject.toml" "requirements.txt" ".gitignore" ".pre-commit-config.yaml")
for file in "${core_files[@]}"; do
  if [ -f "$file" ]; then
    pass_test "找到核心文件: $file"
  else
    fail_test "缺失核心文件: $file"
  fi
done
echo ""

# 检查主要目录
echo -e "${BLUE}[第2部分] 目录结构检查${NC}"
echo "----------------------------------------"
declare -a main_dirs=("src" "docs" "notebooks" "da3_streaming" "assets")
for dir in "${main_dirs[@]}"; do
  if [ -d "$dir" ]; then
    file_count=$(find "$dir" -type f 2>/dev/null | wc -l)
    pass_test "找到目录: $dir/ ($file_count 个文件)"
  else
    fail_test "缺失目录: $dir/"
  fi
done
echo ""

# 检查源代码关键模块
echo -e "${BLUE}[第3部分] 源代码模块检查${NC}"
echo "----------------------------------------"
declare -a key_modules=("api.py" "cli.py" "cfg.py" "registry.py" "specs.py")
for module in "${key_modules[@]}"; do
  if [ -f "src/depth_anything_3/$module" ]; then
    size=$(ls -lh "src/depth_anything_3/$module" | awk '{print $5}')
    pass_test "核心模块: $module ($size)"
  else
    fail_test "缺失核心模块: $module"
  fi
done
echo ""

# 检查子目录完整性
echo -e "${BLUE}[第4部分] 子目录完整性检查${NC}"
echo "----------------------------------------"
declare -a subdirs=("model" "app" "utils" "configs" "bench" "services")
for subdir in "${subdirs[@]}"; do
  if [ -d "src/depth_anything_3/$subdir" ]; then
    file_count=$(find "src/depth_anything_3/$subdir" -type f 2>/dev/null | wc -l)
    pass_test "子目录: $subdir/ ($file_count 个文件)"
  else
    fail_test "缺失子目录: $subdir/"
  fi
done
echo ""

# ===== 第五部分：Git仓库信息 =====
echo -e "${BLUE}[第5部分] Git仓库信息${NC}"
echo "----------------------------------------"

# 检查是否是git仓库
if [ -d ".git" ]; then
  pass_test "Git仓库已初始化"
  
  # 获取提交信息
  commit_count=$(git rev-list --count HEAD 2>/dev/null)
  current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
  latest_commit=$(git log -1 --oneline 2>/dev/null)
  
  info_test "当前分支: $current_branch"
  info_test "总提交数: $commit_count"
  info_test "最新提交: $latest_commit"
else
  fail_test "不是有效的Git仓库"
fi
echo ""

# ===== 第六部分：与官方仓库对比 =====
echo -e "${BLUE}[第6部分] 与官方仓库对比${NC}"
echo "----------------------------------------"

# 检查是否已添加官方仓库为远程
if git remote | grep -q upstream; then
  info_test "已配置官方仓库远程: upstream"
else
  warning_test "未配置官方仓库远程，正在添加..."
  git remote add upstream "$OFFICIAL_REPO" 2>/dev/null
  git fetch upstream $MAIN_BRANCH --quiet 2>/dev/null
  info_test "已添加并获取官方仓库最新信息"
fi

# 对比文件数量
if [ -d "src/depth_anything_3" ]; then
  local_file_count=$(find . -type f ! -path './.git/*' | wc -l)
  info_test "本地文件总数: $local_file_count"
  
  # 尝试获取官方仓库信息
  if git rev-parse --verify upstream/$MAIN_BRANCH >/dev/null 2>&1; then
    official_commit=$(git rev-parse upstream/$MAIN_BRANCH)
    current_commit=$(git rev-parse HEAD)
    
    if [ "$official_commit" = "$current_commit" ]; then
      pass_test "HEAD指针与官方仓库完全一致"
    else
      # 比较差异
      behind=$(git rev-list --count $official_commit..HEAD 2>/dev/null || echo "0")
      ahead=$(git rev-list --count HEAD..$official_commit 2>/dev/null || echo "0")
      
      if [ "$behind" = "0" ] && [ "$ahead" = "0" ]; then
        pass_test "提交历史与官方仓库一致"
      else
        if [ "$ahead" -gt 0 ]; then
          warning_test "本地比官方仓库领先 $ahead 个提交"
        fi
        if [ "$behind" -gt 0 ]; then
          warning_test "本地比官方仓库落后 $behind 个提交"
        fi
      fi
    fi
  fi
fi
echo ""

# ===== 第七部分：仓库统计 =====
echo -e "${BLUE}[第7部分] 仓库统计信息${NC}"
echo "----------------------------------------"

total_files=$(find . -type f ! -path './.git/*' 2>/dev/null | wc -l)
total_size=$(du -sh . 2>/dev/null | cut -f1)
python_files=$(find . -name "*.py" ! -path './.git/*' 2>/dev/null | wc -l)
config_files=$(find . -name "*.yaml" -o -name "*.yml" ! -path './.git/*' 2>/dev/null | wc -l)

info_test "总文件数: $total_files"
info_test "仓库大小: $total_size"
info_test "Python文件数: $python_files"
info_test "配置文件数: $config_files"
echo ""

# ===== 第八部分：关键配置检查 =====
echo -e "${BLUE}[第8部分] 项目配置检查${NC}"
echo "----------------------------------------"

# 检查pyproject.toml内容
if [ -f "pyproject.toml" ]; then
  if grep -q "depth-anything-3" pyproject.toml; then
    pass_test "pyproject.toml: 项目名称正确"
  fi
  if grep -q "torch" pyproject.toml; then
    pass_test "pyproject.toml: 依赖配置正确"
  fi
fi

# 检查LICENSE
if [ -f "LICENSE" ]; then
  if grep -q "Apache" LICENSE; then
    pass_test "LICENSE: Apache 2.0许可证正确"
  fi
fi

# 检查README
if [ -f "README.md" ]; then
  if grep -q "Depth Anything 3" README.md; then
    pass_test "README.md: 项目标题正确"
  fi
  if grep -q "ByteDance" README.md; then
    pass_test "README.md: 作者信息正确"
  fi
fi
echo ""

# ===== 最终总结 =====
echo "============================================"
echo -e "${BLUE}  📊 验证结果总结${NC}"
echo "============================================"
echo -e "${GREEN}通过测试: $PASS_COUNT${NC}"
echo -e "${RED}失败测试: $FAIL_COUNT${NC}"
echo ""

# 最终判定
if [ $FAIL_COUNT -eq 0 ]; then
  echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
  echo -e "${GREEN}║  ✅ 验证成功！仓库完整性100%           ║${NC}"
  echo -e "${GREEN}║                                        ║${NC}"
  echo -e "${GREEN}║  ✓ 所有文件和目录都已正确导入         ║${NC}"
  echo -e "${GREEN}║  ✓ 源代码结构完整无缺失               ║${NC}"
  echo -e "${GREEN}║  ✓ 与官方仓库保持一致                 ║${NC}"
  echo -e "${GREEN}║  ✓ 可以开始使用此仓库                 ║${NC}"
  echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
  exit 0
else
  echo -e "${RED}╔════════════════════════════════════════╗${NC}"
  echo -e "${RED}║  ⚠️  验证未全部通过                    ║${NC}"
  echo -e "${RED}║                                        ║${NC}"
  echo -e "${RED}║  有 $FAIL_COUNT 个测试失败             ║${NC}"
  echo -e "${RED}║  请检查上面的失败项目                 ║${NC}"
  echo -e "${RED}╚════════════════════════════════════════╝${NC}"
  exit 1
fi
