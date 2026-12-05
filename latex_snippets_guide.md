# LaTeX Snippets Guide

This configuration uses `LuaSnip` alongside `iurimateus/luasnip-latex-snippets.nvim` (based on Gilles Castel's famous LaTeX snippet collection).

## Manual Expansion Philosophy

By default, many Gilles Castel snippets fire automatically as you type. In `lua/config/snippets.lua`, every autosnippet registration is wrapped and converted into an ordinary manual snippet. Nothing expands unexpectedly while you write prose or variable names—every trigger requires an explicit `<Tab>` press.

- Press `<Tab>` in Insert mode to expand the trigger immediately before your cursor, or to jump to the next tabstop inside an active snippet.
- Press `<S-Tab>` to jump backward to a previous tabstop.
- Math-mode snippets rely on VimTeX syntax detection (`vimtex#syntax#in_mathzone()`), so they expand inside `$ ... $`, `\[ ... \]`, `equation`, `align`, and similar math environments.

## Custom Greek Letter Snippets

Defined directly in `lua/config/snippets.lua`, these triggers work in both `tex` and `markdown` files whenever your cursor is inside a math zone. Type the `@`-prefixed trigger and press `<Tab>`:

- **Lowercase**: `@a` (`\alpha`), `@b` (`\beta`), `@g` (`\gamma`), `@d` (`\delta`), `@e` (`\epsilon`), `@ve` (`\varepsilon`), `@z` (`\zeta`), `@h` (`\eta`), `@q` (`\theta`), `@vq` (`\vartheta`), `@i` (`\iota`), `@k` (`\kappa`), `@vk` (`\varkappa`), `@l` (`\lambda`), `@m` (`\mu`), `@n` (`\nu`), `@x` (`\xi`), `@p` (`\pi`), `@vp` (`\varpi`), `@r` (`\rho`), `@vr` (`\varrho`), `@s` (`\sigma`), `@vs` (`\varsigma`), `@t` (`\tau`), `@u` (`\upsilon`), `@f` (`\phi`), `@vf` (`\varphi`), `@c` (`\chi`), `@y` (`\psi`), `@w` (`\omega`).
- **Uppercase**: `@G` (`\Gamma`), `@D` (`\Delta`), `@Q` (`\Theta`), `@L` (`\Lambda`), `@X` (`\Xi`), `@P` (`\Pi`), `@S` (`\Sigma`), `@U` (`\Upsilon`), `@F` (`\Phi`), `@Y` (`\Psi`), `@W` (`\Omega`).

## Gilles Castel Style Snippets Reference

The following triggers come from `luasnip-latex-snippets.nvim`. Because `lua/config/snippets.lua` converts them to manual snippets, type the trigger and press `<Tab>` to expand.

## Math Mode Entry and Environments

- `mk` (Text mode): Inline math `$ ... $`
- `dm` (Text mode): Display math `\[ ... \]`
- `beg` (Beginning of line): `\begin{env} ... \end{env}` with mirrored environment name
- `ali` (Beginning of line): `\begin{align*} ... \end{align*}`
- `case` (Math mode): `\begin{cases} ... \end{cases}`
- `pmat` (Math mode): `\begin{pmatrix} ... \end{pmatrix}`
- `bmat` (Math mode): `\begin{bmatrix} ... \end{bmatrix}`
- `enum` (Beginning of line): `\begin{enumerate} ... \end{enumerate}`
- `item` (Beginning of line): `\begin{itemize} ... \end{itemize}`
- `desc` (Beginning of line): `\begin{description} ... \end{description}`
- `fig` (Beginning of line): Standard LaTeX `figure` environment
- `table` (Beginning of line): Standard LaTeX `table` environment
- `pac` (Beginning of line): `\usepackage[options]{package}`
- `template` (Beginning of line): Full starter LaTeX article preamble and document skeleton

## Fractions, Powers, and Subscripts

- `//` (Math mode): `\frac{num}{den}`
- `(expr)/` (Math mode): Wraps preceding parenthesized or token expression into `\frac{expr}{den}`
- `sr` (Math mode, postfix): Squared `^2`
- `cb` (Math mode, postfix): Cubed `^3`
- `td` (Math mode, postfix): General superscript `^{...}`
- `rd` (Math mode, postfix): Parenthesized superscript `^{(...)}`
- `__` (Math mode, postfix): Subscript `_{...}`
- `([A-Za-z])(\d)` (Math mode): Auto-subscript single digit, e.g., `x1` + `<Tab>` expands to `x_1`
- `([A-Za-z])_(\d\d)` (Math mode): Braced two-digit subscript, e.g., `x_12` + `<Tab>` expands to `x_{12}`
- `xnn` (Math mode): `x_{n}`
- `ynn` (Math mode): `y_{n}`
- `xii` (Math mode): `x_{i}`
- `yii` (Math mode): `y_{i}`
- `xjj` (Math mode): `x_{j}`
- `yjj` (Math mode): `y_{j}`
- `xp1` (Math mode): `x_{n+1}`
- `xmm` (Math mode): `x_{m}`
- `sq` (Math mode): `\sqrt{...}`
- `invs` (Math mode, postfix): Inverse `^{-1}`
- `compl` (Math mode, postfix): Complement `^{c}`
- `conj` (Math mode, postfix): Complex conjugate `\overline{...}`

## Accents, Vectors, and Delimiters

- `bar` (Math mode): `\overline{...}` (also works postfix, e.g., `xbar` + `<Tab>` expands to `\overline{x}`)
- `hat` (Math mode): `\hat{...}` (also works postfix, e.g., `xhat` + `<Tab>` expands to `\hat{x}`)
- `vec` / `v,.` / `v.,` (Math mode, postfix): Vector `\vec{...}`
- `lr` / `lr(` / `lr|` / `lr{` / `lr[` / `lra` (Math mode): Auto-sized `\left( ... \right)`, `\left| ... \right|`, `\left\{ ... \right\}`, `\left[ ... \right]`, `\left< ... \right>`
- `ceil` (Math mode): `\left\lceil ... \right\rceil`
- `floor` (Math mode): `\left\lfloor ... \right\rfloor`
- `norm` (Math mode): `\| ... \|`
- `<>` (Math mode): `\langle ... \rangle`

## Calculus, Sums, and Limits

- `sum` (Math mode): `\sum_{n=1}^{\infty}`
- `prod` (Math mode): `\prod_{n=1}^{\infty}`
- `lim` (Math mode): `\lim_{n \to \infty}`
- `limsup` (Math mode): `\limsup_{n \to \infty}`
- `dint` (Math mode): Definite integral `\int_{-\infty}^{\infty} ... \,dx`
- `part` (Math mode): Partial derivative `\frac{\partial V}{\partial x}`
- `taylor` (Math mode): Taylor series expansion template
- `ooo` (Math mode): `\infty`

## Relations, Logic, Sets, and Fonts

- `==` (Math mode): `&= ... \\` (for `align` blocks)
- `!=` (Math mode): `\neq`
- `<=` (Math mode): `\leq`
- `>=` (Math mode): `\geq`
- `~=` (Math mode): `\approx`
- `~~` (Math mode): `\sim`
- `>>` / `<<` (Math mode): `\gg` / `\ll`
- `->` (Math mode): `\to`
- `<->` (Math mode): `\leftrightarrow`
- `!>` (Math mode): `\mapsto`
- `=>` (Math mode): `\implies`
- `=<` (Math mode): `\impliedby`
- `iff` (Math mode): `\iff`
- `EE` (Math mode): `\exists`
- `AA` (Math mode): `\forall`
- `inn` (Math mode): `\in`
- `notin` (Math mode): `\not\in`
- `cc` (Math mode): `\subset`
- `\\\\\\` (Math mode): `\setminus`
- `Nn` (Math mode): `\cap`
- `UU` (Math mode): `\cup`
- `uuu` (Math mode): `\bigcup_{i \in I}`
- `nnn` (Math mode): `\bigcap_{i \in I}`
- `OO` (Math mode): `\emptyset`
- `RR` (Math mode): `\mathbb{R}`
- `QQ` (Math mode): `\mathbb{Q}`
- `ZZ` (Math mode): `\mathbb{Z}`
- `NN` (Math mode): `\mathbb{N}`
- `CC` (Math mode): `\mathbb{C}`
- `mcal` (Math mode): `\mathcal{...}`
- `frak` (Math mode): `\mathfrak{...}`
- `tt` (Math mode): `\text{...}`
- `bf` (Text mode): `\textbf{...}`
- `ita` (Text mode): `\textit{...}`
- `und` (Text mode): `\underline{...}`
- `SI` (Text and Math mode): `\SI{value}{unit}`
- `fun` (Math mode): Function signature `f : \mathbb{R} \to \mathbb{R} :`
- `cvec` (Math mode): Column vector `\begin{pmatrix} x_1 \\ \vdots \\ x_n \end{pmatrix}`
- `rij` (Math mode): Sequence `(x_n)_{n \in \mathbb{N}}`