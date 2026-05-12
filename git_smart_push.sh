#!/bin/bash

# ==============================================================================
# 脚本名称: git_smart_push.sh
# 描述: 一个智能的 Git 自动化工作流脚本，包含安全检查、交互输入和彩色日志
# 用法: ./git_smart_push.sh "你的提交信息"
#       或者不带参数运行: ./git_smart_push.sh (会提示输入信息)
# ==============================================================================

# --- 颜色定义 ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# --- 配置 ---
PROTECTED_BRANCHES=("master" "main") # 受保护的分支列表

# --- 辅助函数 ---

# 打印带颜色的信息
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# 检查是否在 Git 仓库中
check_git_repo() {
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
        log_error "当前目录不是 Git 仓库!"
        exit 1
    fi
}

# 获取当前分支名称
get_current_branch() {
    git branch --show-current
}

# 检查是否有未提交的更改
check_changes() {
    if [ -z "$(git status --porcelain)" ]; then
        log_warning "工作区是干净的，没有需要提交的更改。"
        exit 0
    fi
}

# 检查是否在受保护分支
check_protected_branch() {
    local current_branch=$(get_current_branch)
    
    for branch in "${PROTECTED_BRANCHES[@]}"; do
        if [ "$current_branch" == "$branch" ]; then
            log_error "禁止直接在 '$current_branch' 分支上进行推送操作!"
            log_info "请先切换到特性分支或创建新分支。"
            exit 1
        fi
    done
}

# --- 主逻辑 ---

main() {
    log_info "=== 启动 Git 智能工作流 ==="
    
    # 1. 环境检查
    check_git_repo
    check_changes
    check_protected_branch
    
    # 2. 处理提交信息
    local commit_message="$1"
    if [ -z "$commit_message" ]; then
        # 如果没有提供参数，进入交互模式
        echo -n -e "${YELLOW}[INPUT]${NC} 请输入提交信息: "
        read commit_message
        
        if [ -z "$commit_message" ]; then
            log_error "提交信息不能为空!"
            exit 1
        fi
    else
        log_info "使用提供的提交信息: $commit_message"
    fi

    # 3. 执行 Git 操作链
    log_info "正在添加文件到暂存区..."
    git add .

    log_info "正在提交更改..."
    # 使用 -A 等同于 add . + commit，这里为了演示分开写
    if git commit -m "$commit_message"; then
        log_success "本地提交成功!"
    else
        log_error "提交失败，请检查 Git 状态。"
        exit 1
    fi

    log_info "正在拉取远程最新代码以避免冲突..."
    # 尝试拉取，如果失败则提示
    if ! git pull --rebase origin $(get_current_branch); then
        log_warning "自动拉取失败或发生冲突，请手动解决冲突后再推送。"
        log_info "你可以运行 'git push' 稍后重试。"
        # 注意：这里不退出脚本，允许用户选择是否强制推送
    fi

    log_info "正在推送到远程仓库..."
    if git push origin $(get_current_branch); then
        log_success "🚀 推送成功! 你的代码已上传。"
    else
        log_error "推送失败。可能是由于权限问题或远程分支不存在。"
        exit 1
    fi
    
    log_success "=== 工作流结束 ==="
}

# 执行主函数
main "$@"
