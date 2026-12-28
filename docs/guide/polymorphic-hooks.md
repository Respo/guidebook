## Polymorphic Hooks & DOM Behaviors

`respo.hooks`（自 `respo.calcit 0.21.0` 起内置）在保留既有 `defcomp`、`>>`、`DomProps` 与单参数类型槽派发合同的前提下，把组件局部状态、瞬态引用、非覆盖式 DOM 行为挂载与 UI 插件统一到静态类型的名义句柄与多态 Trait 体系上。

### 1. 显式 Cursor 名义句柄 vs 调用顺序数组

React 等框架依赖渲染期隐式的 Hook 调用顺序数组定位状态，一旦在条件分支、循环或辅助函数中改变调用次数就会错位。Respo Hooks 采用完全显式的设计：

- **Cursor 即身份**：每个 Hook 都显式接收一个由 `respo.core/>>` 派生的 `States` 子分支（如 `(>> states :filter)`），状态坐标直接对应不可变状态树中的 `List<respo.schema/CoordKey>` 路径。
- **名义句柄 + 多态 Trait**：Hook 返回具名 Struct 或 Enum（如 `StateSlot<S>`、`ToggleHook`、`ElementScrollHook`、`MarkdownViewerPlugin`），通过静态 Trait 方法（`.get`、`.update!`、`.attach`、`.scrolled?`、`.ui`）暴露能力，由编译器在预处理期直接完成类型证明与方法分派。
- **可自由组合与持久化恢复**：因为坐标显式，Hook 可以封装进普通辅助函数、在条件分支中按需构造，或在列表渲染中用 `(>> states item-id)` 按业务键隔离，且可与 Store 快照序列化恢复协同工作。

### 2. 根部 `state-op` 绑定（告别逐层 `*-with` 透传）

现代 Respo 入口通过 `:type-slots` 绑定应用级名义操作枚举 `:dispatch-op`，事件回调中的 `d!` 只接收一个 `*dispatch-op` 值并返回 `Unit`。为了让任意深度的通用 Hook 与第三方插件都能直接构造宿主应用的状态更新操作而无需逐层传入 `use-*-with` 回调，`respo.hooks` 提供三级状态操作构造器解析链：

1. **作用域树绑定 `respo.hooks/bind-states-op`**：在根组件将 `(cursor, next-state) -> *dispatch-op` 绑定到 `(:states store)` 上；所有通过 `respo.core/>>` 派生的子分支都会自动继承该构造器。
2. **Reel 便捷绑定 `reel.typed/bind-reel-states`**：面向 `reel.calcit 0.12.0+` 应用，一步完成从 `(:store reel)` 提取 `:states`（缺省回退为空 Map）并绑定 `state-op`。
3. **应用级全局注册 `respo.hooks/register-states-op!`**：在 `main!` 启动时注册进程级回退构造器，供未经过 `bind-states-op` 包装的独立状态分支使用。

解析优先级固定为：**当前分支继承的 `bind-states-op` → 全局 `register-states-op!` → 默认 `:states` 枚举回退**。

```cirru
ns doc.hooks.binding
  :require
    respo.core :refer $ >>
    respo.hooks :refer $ bind-states-op use-state build-states-op
    reel.typed :refer $ State new-reel bind-reel-states
    docs-workflow.schema :refer $ Store Op StateValue
    app.schema :refer $ store

let
    empty-payload $ assert-type ({}) (Map respo.schema/CoordKey StateValue)
    next-payload $ assert-type ({} (:query |hooks)) (Map respo.schema/CoordKey StateValue)
    ; 方式 A：直接从 Store 的 :states 绑定（推荐通用写法）
    states-a $ bind-states-op (:states store) $ fn (cursor next-state)
      fn-type $ Fn (List respo.schema/CoordKey) (Map respo.schema/CoordKey StateValue) $ -> Op
      Op :states cursor next-state
    slot-a $ use-state (>> states-a :search) (Map respo.schema/CoordKey StateValue) empty-payload
    ; 方式 B：从 Reel State<Op, Store> 一步提取 :states 并绑定
    reel0 $ assert-type (new-reel store) (State Op Store)
    states-b $ bind-reel-states reel0 $ fn (cursor next-state)
      fn-type $ Fn (List respo.schema/CoordKey) (Map respo.schema/CoordKey StateValue) $ -> Op
      Op :states cursor next-state
    branch-b $ >> states-b :search
  assert= ([] :search) $ .cursor slot-a
  assert= (Op :states ([] :search) next-payload)
    build-states-op branch-b ([] :search) next-payload
```

绑定完成后，整棵组件树内的 `use-state`、`use-toggle`、`use-scroll` 以及 `respo-alerts`、`respo-message`、`respo-value`、`respo-markdown` 插件均可直接向 `d!` 派发宿主的具名 `Op`。

### 3. 核心本地状态与瞬态引用 Hooks

`respo.hooks` 提供一组覆盖高频局部交互的静态类型核心 Hooks：

| Hook | 返回类型与实现 Trait | 核心方法 | 适用场景 |
| --- | --- | --- | --- |
| `use-state` | `StateSlot<S>` (`StateSlotOps`) | `.get` `.cursor` `.set!` `.update!` `.reset!` | 任意具名 Struct / Enum / 标量局部状态；内部复用 `pick-state` 支持从持久化 Map 解码恢复 |
| `use-text-state` / `use-num-state` | `StateSlot<String>` / `StateSlot<Number>` | 同 `StateSlotOps` | 输入框草稿文本、计数器、分页页码等标量快捷入口 |
| `use-toggle` | `ToggleHook` (`ToggleOps`) | `.on?` `.cursor` `.set!` `.toggle!` `.turn-on!` `.turn-off!` | 紧凑视图开关、筛选折叠、布尔标志位 |
| `use-disclosure` | `DisclosureHook` (`OverlayOps`) | `.open?` `.open!` `.close!` `.toggle!` | 弹层、抽屉、下拉菜单等显隐状态控制 |
| `use-ref` | `EphemeralRef<T>` (`EphemeralRefOps`) | `.get-ref` `.set-ref!` `.update-ref!` `.clear-ref!` | 按 cursor 隔离但不进入可序列化 `States` 树的瞬态可变引用（DOM 句柄、定时器、高频采样值） |

下面的原生示例使用 `make-hook-sandbox` 演示 `use-state`、`use-toggle`、`use-disclosure` 与 `use-ref` 的完整读写周期：

```cirru
ns doc.hooks.core
  :require
    respo.core :refer $ >>
    respo.hooks :refer $ make-hook-sandbox use-state use-toggle use-disclosure use-ref clear-ephemeral-refs-under!

let
    sandbox $ make-hook-sandbox
    d! $ .dispatcher sandbox
    draft0 $ use-state (>> (.states sandbox) :draft) String |initial
    compact0 $ use-toggle (>> (.states sandbox) :compact) false
    drawer0 $ use-disclosure (>> (.states sandbox) :drawer) false
    renders $ use-ref (>> (.states sandbox) :metrics) 0
  assert= |initial $ .get draft0
  assert= ([] :draft) $ .cursor draft0
  .set! draft0 |edited d!
  .toggle! compact0 d!
  .open! drawer0 d!
  .update-ref! renders inc
  assert= 1 $ .get-ref renders
  let
      draft1 $ use-state (>> (.states sandbox) :draft) String |initial
      compact1 $ use-toggle (>> (.states sandbox) :compact) false
      drawer1 $ use-disclosure (>> (.states sandbox) :drawer) false
    assert= |edited $ .get draft1
    assert= true $ .on? compact1
    assert= true $ .open? drawer1
    .reset! draft1 d!
  let
      draft2 $ use-state (>> (.states sandbox) :draft) String |initial
    assert= |initial $ .get draft2
    assert= 4 $ .dispatch-count sandbox
  ; 按 cursor 前缀清理卸载子树下的瞬态引用
  clear-ephemeral-refs-under! $ [] :metrics
  assert= 0 $ .get-ref $ use-ref (>> (.states sandbox) :metrics) 0
```

### 4. 非侵入式 DOM 行为组合与多态 `Scrollable`

过去向同一个容器节点同时挂载多个 DOM `:ref` 或多个 `:on-scroll` / `:on-click` 监听器时，手写 Map 合并极易互相覆盖。`respo.hooks` 为 `respo.schema/DomProps` 实现了 `DomPropsChainOps`，并定义了 `DomBehavior` 与 `Scrollable` 两个正交多态契约：

- **`DomPropsChainOps`（在 `DomProps` 上直接链式调用）**：
  - `.chain-ref`：按注册顺序串联多个 `(JsNullish DomElement) -> Unit` 引用回调，不覆盖已有 `:ref`。
  - `.chain-on`：按注册顺序串联同一事件名（自动归一化 `:on-scroll` / `:scroll`、`:on-click` / `:click` 等）的多个 `EventHandler`，保留业务监听器与行为监听器同时执行。
  - `.attach-behavior`：接收任意满足 `B: DomBehavior` 的行为对象，委托调用 `(.attach behavior props)` 返回增强后的 `DomProps`。
- **`use-scroll`（同时实现 `DomBehavior` 与 `Scrollable`）**：
  - 通过 `(scroll-options)` 配置 `.with-sticky-threshold`（吸顶阈值，默认 `8`）、`.with-bottom-offset`（触底偏移，默认 `24`）与可选 `.with-on-reach-bottom` 触底回调。
  - 将 60fps 连续变化的原始 `scrollTop` 保存在 `EphemeralRef`（通过 `.raw-top` 读取），**仅当 `:scrolled?` 或 `:near-bottom?` 跨越阈值发生布尔跳变时才向 Store 派发状态更新**，避免高频滚动重绘整棵虚拟 DOM。
  - 提供 `.scroll-to-top!` 方法控制挂载容器平滑回到顶部。
- **面向 `Scrollable` 编程的 UI 组件（`respo-ui.comp` `0.17.0+`）**：
  - `comp-sticky-bar (content scroll-source options)` 与 `comp-back-top (scroll-source options)` 通过泛型约束 `(:where (S Scrollable))` 消费任意滚动源，既可传入 `use-scroll` 返回的 `ElementScrollHook`，也可传入应用自定义的虚拟列表滚动载体。

```cirru.no-run
ns doc.hooks.feed
  :require
    respo.core :refer $ div span >> <>
    respo.schema :refer $ DomProps States Element RespoEvent
    respo.hooks :refer $ use-scroll scroll-options
    respo-ui.comp :refer $ comp-sticky-bar comp-back-top
    docs-workflow.schema :refer $ Op

let
    render-feed $ fn (states)
      fn-type $ Fn States (-> Element) $ :features :io :js-ffi :state
      let
          feed-scroll $ use-scroll (>> states :feed-scroll)
            -> (scroll-options)
              .with-sticky-threshold 12
              .with-bottom-offset 32
        div
          ->
            DomProps :class-name $ Some |feed-viewport
            .attach-behavior feed-scroll
            .chain-on :scroll $ fn (_e _d!)
              fn-type $ Fn RespoEvent (Fn Op (-> Unit) (:features :io :state)) $ -> Unit
              ; 业务自定义监听器与 feed-scroll 内部监听器按序共存，互不覆盖
              , &unit
          comp-sticky-bar
            span ({}) $ <>
              if (.scrolled? feed-scroll) "|Pinned Header" "|Top Header"
            , feed-scroll None
          div ({})
            <> $ str "|Near bottom: " (.near-bottom? feed-scroll)
          comp-back-top feed-scroll None
  , &unit
```

### 5. 标准插件契约 `RespoPlugin` 与无头单元测试沙箱

#### 统一 `.ui` 挂载契约：`RespoPlugin`

Respo 生态中的有状态交互插件统一实现 `respo.hooks/RespoPlugin` Trait（仅要求一个零参数方法 `.ui -> respo.schema/Component`），同时在各自领域 Trait 上暴露命令与配置方法：

| 模块与最低版本 | Hook 构造入口 | 渲染挂载 | 领域 Trait 与常用方法 |
| --- | --- | --- | --- |
| `Respo/alerts.calcit` (`0.15.0+`) | `use-alert` / `use-confirm` / `use-prompt` / `use-modal` / `use-modal-menu` / `use-drawer` | `(.ui plugin)`（兼容旧 `.render`） | `.show` / `.close`；`use-modal` 与 `use-drawer` 同时实现 `OverlayOps`（`.open?` `.open!` `.close!` `.toggle!`） |
| `Respo/respo-message.calcit` (`0.5.0+`) | `use-toast (>> states :toast) (toast-options)` | `(.ui toast)` | `ToastHookOps`：`.info!` `.warn!` `.error!` `.push!` `.remove!` `.clear!` `.items` |
| `Respo/respo-value.calcit` (`0.8.0+`) | `use-value-inspector (>> states :inspector) data` | `(.ui inspector)` | `ValueInspectorOps`：`.with-level` `.level` `.folded?` `.toggle!`（另有三参数 `comp-inspected-value`） |
| `Respo/respo-markdown.calcit` (`0.9.30+`) | `use-markdown-viewer (>> states :doc) initial-md` | `(.ui viewer)` | `MarkdownViewerOps`：`.source` `.set-source!` `.mode` `.raw?` `.preview?` `.toggle-source!` `.reset!` `.with-highlight` `.with-title` `.with-class-name` |

在根部完成 `bind-states-op` 后，组合多个生态插件只需分配独立 cursor 并把 `(.ui plugin)` 放入节点树：

```cirru
ns doc.hooks.plugin
  :require
    respo.core :refer $ >>
    respo.schema :refer $ Component
    respo.hooks :refer $ RespoPlugin make-hook-sandbox
    respo-md.comp.md :refer $ use-markdown-viewer

let
    sandbox $ make-hook-sandbox
    d! $ .dispatcher sandbox
    mount-plugin $ fn (plugin)
      fn-type $ Fn P (-> Component) (:generics P) (:where (P RespoPlugin)) (:features :io :state)
      .ui plugin
    viewer0 $ ->
      use-markdown-viewer (>> (.states sandbox) :notes) "|# Release 0.21.0\n\n- Polymorphic Hooks"
      .with-title "|Release Notes"
  assert= true $ .preview? viewer0
  assert= false $ .raw? viewer0
  .toggle-source! viewer0 d!
  let
      viewer1 $ use-markdown-viewer (>> (.states sandbox) :notes) "|# Release 0.21.0"
      mounted $ mount-plugin viewer1
    assert= true $ .raw? viewer1
    assert= :comp-markdown-viewer $ :name mounted
```

在同时挂载弹窗、消息通知、Markdown 预览与数据查看器的业务组件中，统一分配独立 cursor 并在节点树末尾渲染 `(.ui plugin)`：

```cirru.no-check
; ns app.comp.workspace
  :require
    respo.core :refer $ defcomp div button >>
    respo-alerts.core :refer $ use-confirm
    respo-message.core :refer $ use-toast toast-options
    respo-md.comp.md :refer $ use-markdown-viewer
    respo-value.comp.value :refer $ use-value-inspector

let
    confirm $ use-confirm (>> states :confirm) ({} (:text "|Reset draft?"))
    toast $ use-toast (>> states :toast) (-> (toast-options) (.with-max-items 4))
    viewer $ use-markdown-viewer (>> states :viewer) doc-text
    inspector $ -> (use-value-inspector (>> states :inspector) debug-store) (.with-level 1)
  div ({})
    .ui viewer
    .ui inspector
    .ui confirm
    .ui toast
```

#### 使用 `make-hook-sandbox` 编写无头单元测试

编写自定义业务 Hook 或 `RespoPlugin` 时，无需启动浏览器或挂载真实 DOM：调用 `respo.hooks/make-hook-sandbox`（或预置状态树的 `make-hook-sandbox-with`）即可获得内存级 `HookSandbox`（`HookSandboxOps`：`.states`、`.dispatcher`、`.dispatch-count`、`.reset-sandbox!`），直接在毫秒级 `calcit test` 定义附带测试中闭环验证状态演进与分支隔离：

```cirru
ns doc.hooks.sandbox
  :require
    respo.core :refer $ >>
    respo.hooks :refer $ make-hook-sandbox-with use-scroll scroll-options sync-scroll-metrics! clear-all-ephemeral-refs!

do
  clear-all-ephemeral-refs!
  let
      seeded $ {}
      sandbox $ make-hook-sandbox-with seeded
      d! $ .dispatcher sandbox
      opts $ -> (scroll-options) (.with-sticky-threshold 20) (.with-bottom-offset 30)
      scroll0 $ use-scroll (>> (.states sandbox) :list) opts
    assert= false $ .scrolled? scroll0
    ; 模拟 scrollTop=10（未越过 20px 阈值）：仅更新 EphemeralRef，不触发 Store dispatch
    sync-scroll-metrics! scroll0 10 800 300 d!
    assert= 10 $ .raw-top scroll0
    assert= 0 $ .dispatch-count sandbox
    ; 模拟 scrollTop=480（同时越过吸顶与触底阈值）：触发 1 次状态派发
    sync-scroll-metrics! scroll0 480 800 300 d!
    assert= 1 $ .dispatch-count sandbox
    let
        scroll1 $ use-scroll (>> (.states sandbox) :list) opts
      assert= true $ .scrolled? scroll1
      assert= true $ .near-bottom? scroll1
  clear-all-ephemeral-refs!
```

### 限制

- `use-ref` 保存在进程内存级瞬态表中，不会随 `(:states store)` 序列化到 `localStorage` 或服务端快照。
- 动态增删大量带 `use-ref` 的子树时，应在卸载生命周期或清理逻辑中调用 `clear-ephemeral-refs-under!` 回收对应 cursor 前缀的瞬态条目。
- `make-hook-sandbox` 仅验证状态分支演进、派发次数与纯组件树构造，真实浏览器滚动测量与焦点行为仍需在 JS/DOM 宿主中验收。
