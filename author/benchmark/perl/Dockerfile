# From the top directory: docker build -f author/benchmark/perl/Dockerfile .
FROM perl:5.43@sha256:5eb8465a1d5c482276411251668cff86156dc87d01578d9590f04e4e45a71496
RUN cpanm --notest --quiet Devel::Mutator@0.03 && rm -rf ~/.cpanm

# Real distributions, always the same version of each
WORKDIR /modules
ADD --checksum=sha256:a75937d1be80fffb31dba997fb9b0655e05902c2f091d40cca7848e5abeccd77 https://cpan.metacpan.org/authors/id/K/KF/KFLY/kura-v0.101.0.tar.gz .
ADD --checksum=sha256:633c7f9ad806d9bb3ff1a75f8655c6b45cc93eb408a837e336f3584cf7955652 https://cpan.metacpan.org/authors/id/K/KF/KFLY/Sub-Meta-v0.151.0.tar.gz .
ADD --checksum=sha256:505bc7cde0ba48d307e35c7899a8e4f35e6e35ba9bb76a5c18c9a6107077950f https://cpan.metacpan.org/authors/id/K/KF/KFLY/Variable-Declaration-v0.61.0.tar.gz .
RUN for file in *.tar.gz; do tar -xzf $file; done && rm *.tar.gz && cpanm --notest --quiet --installdeps ./* && rm -rf ~/.cpanm

WORKDIR /tool
COPY cpanfile META.json Build.PL ./
RUN cpanm --notest --quiet --installdeps . && rm -rf ~/.cpanm
COPY lib lib
COPY script script
RUN perl Build.PL && ./Build && ./Build install

WORKDIR /calc
COPY author/benchmark/perl/lib lib
COPY author/benchmark/perl/t t
