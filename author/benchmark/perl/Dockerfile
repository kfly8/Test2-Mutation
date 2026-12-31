# From the top directory: docker build -f author/benchmark/perl/Dockerfile .
FROM perl:5.42@sha256:6813c28f98c148359403dfde8c5afbb91ffeb39b761832352377fb477bdfc270
RUN cpanm --notest --quiet Devel::Mutator@0.03 App::Test::Generator@0.57 && rm -rf ~/.cpanm

# Well-known distributions, always the same version of each
WORKDIR /modules
ADD --checksum=sha256:ef2d6cab0bad18e3ab1c4e6125cc5f695c7e459899f512451c8fa3ef83fa7fc0 https://cpan.metacpan.org/authors/id/E/ET/ETHER/Try-Tiny-0.32.tar.gz .
ADD --checksum=sha256:b57d80ca6d821c6949ca48b27467d45aba7a9c77346562306facca781a003e44 https://cpan.metacpan.org/authors/id/O/OA/OALDERS/HTTP-Date-6.08.tar.gz .
ADD --checksum=sha256:ef5d2ef099a1a24a6e83ffe543de73337805d3d39c00b84fa205d725ad1a1b63 https://cpan.metacpan.org/authors/id/O/OA/OALDERS/URI-5.40.tar.gz .
ADD --checksum=sha256:fb5a2952649faed07373f220b78004a9c6aba387739133740c1770e9b1f4b108 https://cpan.metacpan.org/authors/id/H/HA/HAARG/Moo-2.005005.tar.gz .
RUN for file in *.tar.gz; do tar -xzf $file; done && rm *.tar.gz && cpanm --notest --quiet --installdeps ./* && rm -rf ~/.cpanm

WORKDIR /tool
COPY cpanfile META.json Makefile.PL Mutation.xs ./
RUN cpanm --notest --quiet --installdeps . && rm -rf ~/.cpanm
COPY lib lib
COPY script script
RUN perl Makefile.PL && make && make install

WORKDIR /calc
COPY author/benchmark/perl/lib lib
COPY author/benchmark/perl/t t

WORKDIR /calendar
COPY author/benchmark/perl/calendar .
