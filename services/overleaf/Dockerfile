FROM sharelatex/sharelatex:latest

RUN tlmgr update --self && \
    tlmgr install \
      xcolor titlesec enumitem hyperref marvosym needspace wasysym etoolbox \
      adjustbox tikz-cd eso-pic textpos tex-gyre psnfss helvetic avantgar \
      courier times ec cm-super pgf collectbox wasy wasy-type1 && \
    mktexlsr && \
    updmap-sys && \
    fmtutil-sys --all
