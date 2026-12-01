# Pasta de cache do condepe

O catálogo e os arquivos Parquet do Observatório ficam em cache em
disco, uma pasta por versão do catálogo; os arquivos de versões antigas
são apagados quando uma versão nova é baixada. O local segue
[`tools::R_user_dir()`](https://rdrr.io/r/tools/userdir.html), como
exige a política do CRAN, e pode ser trocado com
`options(condepe.cache_dir = )` ou a variável `CONDEPE_CACHE_DIR`.

## Usage

``` r
condepe_cache_dir()

condepe_cache_clear()
```

## Value

O caminho da pasta de cache (invisível em `condepe_cache_clear()`).

## Details

O pacote só apaga o que ele mesmo criou. O que ele grava na pasta fica
registrado no arquivo `.condepe-cache`, e tanto a limpeza automática das
versões antigas quanto `condepe_cache_clear()` se limitam a esse
registro: outros arquivos e subpastas que estejam na mesma pasta não são
tocados. Numa pasta sem o registro, `condepe_cache_clear()` avisa e não
apaga nada.

## Examples

``` r
condepe_cache_dir()
#> [1] "/home/runner/.cache/R/condepe"
```
