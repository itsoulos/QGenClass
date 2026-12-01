#ifndef QGEN_ZSCORE_H
#define QGEN_ZSCORE_H
#include <vector>
#include <algorithm>
#include <cmath>
#include <stdexcept>
#include <cstdio>
class ZScore {
public:
    std::vector<double> mean, scale;
    template<class Dataset> void fit(const Dataset &d) {
        if(d.count()<1 || d.dimension()<1) throw std::runtime_error("empty training data");
        const int p=d.dimension();
        std::vector<long double> m(p,0), m2(p,0);
        for(int i=0;i<d.count();++i) {
            auto x=d.getXPoint(i);
            if(x.size()!=size_t(p)) throw std::runtime_error("inconsistent dimensions");
            for(int j=0;j<p;++j) {
                if(!std::isfinite(x[j])) throw std::runtime_error("nonfinite input");
                long double delta=x[j]-m[j]; m[j]+=delta/(i+1); m2[j]+=delta*(x[j]-m[j]);
            }
        }
        mean.resize(p); scale.resize(p);
        for(int j=0;j<p;++j) {
            mean[j]=m[j]; scale[j]=std::sqrt(std::max(0.0L,m2[j]/d.count()));
            if(!std::isfinite(mean[j]) || !std::isfinite(scale[j])) throw std::runtime_error("nonfinite scaling statistics");
            if(scale[j]==0) scale[j]=1;
        }
    }
    template<class Dataset> void transform(Dataset &d) const {
        if(d.count()==0 || size_t(d.dimension())!=mean.size()) throw std::runtime_error("empty data or dimension mismatch");
        for(int i=0;i<d.count();++i) {
            auto x=d.getXPoint(i);
            if(x.size()!=mean.size()) throw std::runtime_error("inconsistent dimensions");
            for(size_t j=0;j<x.size();++j) {
                x[j]=(static_cast<long double>(x[j])-mean[j])/scale[j];
                if(!std::isfinite(x[j])) throw std::runtime_error("nonfinite transformed input");
            }
            d.setPoint(i,x,d.getYPoint(i));
        }
    }
    void print() const {
        for(size_t j=0;j<mean.size();++j) std::printf("ZSCORE feature=%zu mean=%.17g scale=%.17g\n",j+1,mean[j],scale[j]);
    }
};
#endif
